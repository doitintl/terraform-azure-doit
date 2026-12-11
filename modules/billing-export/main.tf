data "azurerm_client_config" "current" {}

data "doit_billing_v2_azure_requirements" "this" {}

locals {
  requirements    = data.doit_billing_v2_azure_requirements.this
  export_settings = local.requirements.export_settings

  subscription_id = lower(coalesce(var.subscription_id, data.azurerm_client_config.current.subscription_id))
  export_scope    = coalesce(var.export_scope, "/subscriptions/${local.subscription_id}")

  configured_resource_group_name = coalesce(var.resource_group_name, local.requirements.defaults.resource_group)
  configured_container_name      = coalesce(var.container_name, local.requirements.defaults.container)
  directory_prefix               = coalesce(var.directory_prefix, local.requirements.defaults.directory_prefix)
  blob_retention_days            = coalesce(var.blob_retention_days, local.requirements.defaults.blob_retention_days)
  configured_storage_account     = coalesce(var.storage_account_name, local.requirements.storage_account_name)

  lighthouse_managing_tenant_id = coalesce(var.lighthouse_managing_tenant_id, local.requirements.lighthouse.managed_by_tenant_id)
  lighthouse_offer_name         = coalesce(var.lighthouse_offer_name, local.requirements.lighthouse.msp_offer_name)

  resource_group_id   = var.create_resource_group ? azurerm_resource_group.this[0].id : data.azurerm_resource_group.existing[0].id
  resource_group_name = var.create_resource_group ? azurerm_resource_group.this[0].name : data.azurerm_resource_group.existing[0].name

  storage_account_id   = var.create_storage_account ? azurerm_storage_account.this[0].id : data.azurerm_storage_account.existing[0].id
  storage_account_name = var.create_storage_account ? azurerm_storage_account.this[0].name : data.azurerm_storage_account.existing[0].name

  storage_account_tags = merge(
    var.tags,
    local.requirements.required_storage_account_tags,
    var.doit_customer_id != null ? { "doit-customer-id" = var.doit_customer_id } : {},
  )

  focus_export_type = contains(try(local.export_settings.optional_export_types, []), "FocusCost") ? "FocusCost" : try(local.export_settings.optional_export_types[0], "FocusCost")
}

resource "azurerm_resource_group" "this" {
  count = var.create_resource_group ? 1 : 0

  name     = local.configured_resource_group_name
  location = var.location
  tags     = var.tags
}

data "azurerm_resource_group" "existing" {
  count = var.create_resource_group ? 0 : 1

  name = local.configured_resource_group_name
}

resource "azurerm_storage_account" "this" {
  count = var.create_storage_account ? 1 : 0

  name                            = local.configured_storage_account
  resource_group_name             = local.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = var.storage_account_replication_type
  account_kind                    = "StorageV2"
  access_tier                     = "Hot"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.storage_account_tags

  lifecycle {
    ignore_changes = [name]
  }
}

data "azurerm_storage_account" "existing" {
  count = var.create_storage_account ? 0 : 1

  name                = var.storage_account_name
  resource_group_name = local.resource_group_name

  lifecycle {
    precondition {
      condition     = !var.create_resource_group
      error_message = "create_resource_group must be false when create_storage_account is false; an existing storage account cannot reside in a resource group being newly created."
    }

    precondition {
      condition     = var.storage_account_name != null
      error_message = "storage_account_name must be set when create_storage_account is false."
    }
  }
}

resource "azurerm_storage_management_policy" "this" {
  count = var.create_storage_account ? 1 : 0

  storage_account_id = azurerm_storage_account.this[0].id

  rule {
    name    = "deleteAfterTwoDays"
    enabled = true

    filters {
      blob_types = ["blockBlob"]
    }

    actions {
      base_blob {
        delete_after_days_since_modification_greater_than = local.blob_retention_days
      }
    }
  }
}

resource "azurerm_storage_container" "this" {
  name                  = local.configured_container_name
  storage_account_id    = local.storage_account_id
  container_access_type = "private"
}

resource "azurerm_lighthouse_definition" "this" {
  count = var.manage_lighthouse_delegation ? 1 : 0

  name               = local.lighthouse_offer_name
  description        = "DoiT Cloud Intelligence Azure billing data export delegation"
  managing_tenant_id = local.lighthouse_managing_tenant_id
  scope              = "/subscriptions/${local.subscription_id}"

  dynamic "authorization" {
    for_each = local.requirements.lighthouse.authorizations
    content {
      principal_id           = coalesce(var.lighthouse_principal_id, authorization.value.principal_id)
      role_definition_id     = authorization.value.role_definition_id
      principal_display_name = authorization.value.display_name
    }
  }
}

resource "azurerm_lighthouse_assignment" "this" {
  count = var.manage_lighthouse_delegation ? 1 : 0

  scope                    = local.resource_group_id
  lighthouse_definition_id = azurerm_lighthouse_definition.this[0].id
}

resource "azapi_resource" "actual_cost_export" {
  type      = "Microsoft.CostManagement/exports@2023-07-01-preview"
  name      = var.actual_cost_export_name
  parent_id = local.export_scope

  body = {
    properties = {
      format                = local.export_settings.file_format
      compressionMode       = local.export_settings.compression_mode
      dataOverwriteBehavior = local.export_settings.data_overwrite_behavior
      partitionData         = true
      deliveryInfo = {
        destination = {
          resourceId     = local.storage_account_id
          container      = azurerm_storage_container.this.name
          rootFolderPath = local.directory_prefix
        }
      }
      definition = {
        type      = local.export_settings.required_export_type
        timeframe = "MonthToDate"
        dataSet = {
          granularity = "Daily"
          configuration = {
            dataVersion = var.actual_cost_dataset_version
          }
        }
      }
      schedule = {
        status     = "Active"
        recurrence = local.export_settings.recurrence
        recurrencePeriod = {
          from = var.export_recurrence_start_date
          to   = var.export_recurrence_end_date
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = timecmp(var.export_recurrence_start_date, var.export_recurrence_end_date) < 0
      error_message = "export_recurrence_start_date must be earlier than export_recurrence_end_date."
    }
  }
}

resource "azapi_resource_action" "run_actual_cost_export" {
  count = var.trigger_initial_run ? 1 : 0

  type        = "Microsoft.CostManagement/exports@2023-07-01-preview"
  resource_id = azapi_resource.actual_cost_export.id
  action      = "run"
  method      = "POST"
  when        = "apply"

  lifecycle {
    replace_triggered_by = [azapi_resource.actual_cost_export.body]
  }
}

resource "azapi_resource" "focus_cost_export" {
  count = var.enable_focus_cost_export ? 1 : 0

  type      = "Microsoft.CostManagement/exports@2023-07-01-preview"
  name      = var.focus_cost_export_name
  parent_id = local.export_scope

  body = {
    properties = {
      format                = local.export_settings.file_format
      compressionMode       = local.export_settings.compression_mode
      dataOverwriteBehavior = local.export_settings.data_overwrite_behavior
      partitionData         = true
      deliveryInfo = {
        destination = {
          resourceId     = local.storage_account_id
          container      = azurerm_storage_container.this.name
          rootFolderPath = local.directory_prefix
        }
      }
      definition = {
        type      = local.focus_export_type
        timeframe = "MonthToDate"
        dataSet = {
          granularity = "Daily"
          configuration = {
            dataVersion = var.focus_cost_dataset_version
          }
        }
      }
      schedule = {
        status     = "Active"
        recurrence = local.export_settings.recurrence
        recurrencePeriod = {
          from = var.export_recurrence_start_date
          to   = var.export_recurrence_end_date
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = lower(var.focus_cost_export_name) != lower(var.actual_cost_export_name)
      error_message = "focus_cost_export_name must differ from actual_cost_export_name (case-insensitive) when enable_focus_cost_export is true."
    }
  }
}

resource "azapi_resource_action" "run_focus_cost_export" {
  count = var.enable_focus_cost_export && var.trigger_initial_run ? 1 : 0

  type        = "Microsoft.CostManagement/exports@2023-07-01-preview"
  resource_id = azapi_resource.focus_cost_export[0].id
  action      = "run"
  method      = "POST"
  when        = "apply"

  lifecycle {
    replace_triggered_by = [azapi_resource.focus_cost_export[0].body]
  }
}

resource "doit_billing_v2_azure_subscription" "this" {
  count = var.register_with_doit ? 1 : 0

  subscription_id  = local.subscription_id
  storage_account  = local.storage_account_name
  resource_group   = local.resource_group_name
  container        = azurerm_storage_container.this.name
  directory_prefix = local.directory_prefix

  depends_on = [
    azurerm_lighthouse_assignment.this,
    azapi_resource.actual_cost_export,
    azapi_resource_action.run_actual_cost_export,
    azapi_resource.focus_cost_export,
    azapi_resource_action.run_focus_cost_export,
  ]
}
