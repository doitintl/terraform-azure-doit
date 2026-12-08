data "azurerm_client_config" "current" {}

locals {
  subscription_id = lower(coalesce(var.subscription_id, data.azurerm_client_config.current.subscription_id))
  export_scope    = coalesce(var.export_scope, "/subscriptions/${local.subscription_id}")

  resource_group_id   = var.create_resource_group ? azurerm_resource_group.this[0].id : data.azurerm_resource_group.existing[0].id
  resource_group_name = var.create_resource_group ? azurerm_resource_group.this[0].name : data.azurerm_resource_group.existing[0].name

  storage_account_id   = var.create_storage_account ? azurerm_storage_account.this[0].id : data.azurerm_storage_account.existing[0].id
  storage_account_name = var.create_storage_account ? azurerm_storage_account.this[0].name : data.azurerm_storage_account.existing[0].name

  storage_account_tags = merge(var.tags, {
    "doit-customer-id" = var.doit_customer_id
  })

  lighthouse_role_contributor         = "b24988ac-6180-42a0-ab88-20f7382dd24c"
  lighthouse_role_delete_registration = "91c1777a-f3dc-4fae-b103-61d183457e46"
}

resource "azurerm_resource_group" "this" {
  count = var.create_resource_group ? 1 : 0

  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

data "azurerm_resource_group" "existing" {
  count = var.create_resource_group ? 0 : 1

  name = var.resource_group_name
}

resource "azurerm_storage_account" "this" {
  count = var.create_storage_account ? 1 : 0

  name                            = var.storage_account_name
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
        delete_after_days_since_modification_greater_than = var.blob_retention_days
      }
    }
  }
}

resource "azurerm_storage_container" "this" {
  name                  = var.container_name
  storage_account_id    = local.storage_account_id
  container_access_type = "private"
}

resource "azurerm_lighthouse_definition" "this" {
  count = var.manage_lighthouse_delegation ? 1 : 0

  name               = var.lighthouse_offer_name
  description        = "DoiT Cloud Intelligence Azure billing data export delegation"
  managing_tenant_id = var.lighthouse_managing_tenant_id
  scope              = "/subscriptions/${local.subscription_id}"

  authorization {
    principal_id           = var.lighthouse_principal_id
    role_definition_id     = local.lighthouse_role_contributor
    principal_display_name = "Contributor role"
  }

  authorization {
    principal_id           = var.lighthouse_principal_id
    role_definition_id     = local.lighthouse_role_delete_registration
    principal_display_name = "Managed Services Registration assignment Delete Role"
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
      format                = "Csv"
      compressionMode       = "None"
      dataOverwriteBehavior = "OverwritePreviousReport"
      partitionData         = true
      deliveryInfo = {
        destination = {
          resourceId     = local.storage_account_id
          container      = azurerm_storage_container.this.name
          rootFolderPath = var.directory_prefix
        }
      }
      definition = {
        type      = "ActualCost"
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
        recurrence = "Daily"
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
      format                = "Csv"
      compressionMode       = "None"
      dataOverwriteBehavior = "OverwritePreviousReport"
      partitionData         = true
      deliveryInfo = {
        destination = {
          resourceId     = local.storage_account_id
          container      = azurerm_storage_container.this.name
          rootFolderPath = var.directory_prefix
        }
      }
      definition = {
        type      = "FocusCost"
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
        recurrence = "Daily"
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
