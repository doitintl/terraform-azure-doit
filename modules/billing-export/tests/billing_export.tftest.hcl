mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      subscription_id = "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA"
      tenant_id       = "11111111-1111-4111-8111-111111111111"
      client_id       = "22222222-2222-4222-8222-222222222222"
      object_id       = "33333333-3333-4333-8333-333333333333"
    }
  }

  mock_data "azurerm_resource_group" {
    defaults = {
      id       = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/resourceGroups/existing-rg"
      location = "westeurope"
    }
  }

  mock_data "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/resourceGroups/existing-rg/providers/Microsoft.Storage/storageAccounts/existingacct1"
    }
  }

  mock_resource "azurerm_resource_group" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/resourceGroups/doit-billing-data-export"
    }
  }

  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/resourceGroups/doit-billing-data-export/providers/Microsoft.Storage/storageAccounts/examplecustomer1"
    }
  }

  mock_resource "azurerm_lighthouse_definition" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/providers/Microsoft.ManagedServices/registrationDefinitions/def-1"
    }
  }

  mock_resource "azurerm_lighthouse_assignment" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/resourceGroups/doit-billing-data-export/providers/Microsoft.ManagedServices/registrationAssignments/assign-1"
    }
  }
}

mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/providers/Microsoft.CostManagement/exports/DoiT-BillingDataExport"
    }
  }
}

variables {
  doit_customer_id     = "examplecustomer"
  storage_account_name = "examplecustomer1"
  location             = "eastus"
}

run "default_creates_rg_storage_lighthouse_and_actual_cost_export" {
  command = apply

  assert {
    condition     = output.subscription_id == "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
    error_message = "Expected subscription_id output to be normalized to lowercase."
  }

  assert {
    condition     = length(azurerm_resource_group.this) == 1 && azurerm_resource_group.this[0].name == "doit-billing-data-export"
    error_message = "Expected default resource group doit-billing-data-export to be created."
  }

  assert {
    condition = (
      length(azurerm_storage_account.this) == 1 &&
      azurerm_storage_account.this[0].name == "examplecustomer1" &&
      azurerm_storage_account.this[0].account_tier == "Standard" &&
      azurerm_storage_account.this[0].account_replication_type == "LRS" &&
      azurerm_storage_account.this[0].account_kind == "StorageV2" &&
      azurerm_storage_account.this[0].access_tier == "Hot" &&
      azurerm_storage_account.this[0].https_traffic_only_enabled == true &&
      azurerm_storage_account.this[0].min_tls_version == "TLS1_2" &&
      azurerm_storage_account.this[0].allow_nested_items_to_be_public == false &&
      azurerm_storage_account.this[0].tags["doit-customer-id"] == "examplecustomer"
    )
    error_message = "Storage account configuration or required doit-customer-id ownership tag does not match DoiT requirements."
  }

  assert {
    condition = (
      length(azurerm_storage_management_policy.this) == 1 &&
      azurerm_storage_management_policy.this[0].rule[0].name == "deleteAfterTwoDays" &&
      azurerm_storage_management_policy.this[0].rule[0].actions[0].base_blob[0].delete_after_days_since_modification_greater_than == 2
    )
    error_message = "Expected default 2-day blockBlob lifecycle deletion policy."
  }

  assert {
    condition     = azurerm_storage_container.this.name == "exportcontainer" && azurerm_storage_container.this.container_access_type == "private"
    error_message = "Expected private exportcontainer blob container."
  }

  assert {
    condition = (
      length(azurerm_lighthouse_definition.this) == 1 &&
      azurerm_lighthouse_definition.this[0].managing_tenant_id == "5c0d2242-8740-49a1-9284-8dbb6365df6e" &&
      azurerm_lighthouse_definition.this[0].name == "Doit billing data export" &&
      length(azurerm_lighthouse_definition.this[0].authorization) == 2 &&
      length(azurerm_lighthouse_assignment.this) == 1
    )
    error_message = "Expected Azure Lighthouse definition and assignment with DoiT managing tenant and two authorizations."
  }

  assert {
    condition = (
      azapi_resource.actual_cost_export.name == "DoiT-BillingDataExport" &&
      azapi_resource.actual_cost_export.parent_id == "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa" &&
      azapi_resource.actual_cost_export.body.properties.partitionData == true &&
      azapi_resource.actual_cost_export.body.properties.format == "Csv" &&
      azapi_resource.actual_cost_export.body.properties.compressionMode == "None" &&
      azapi_resource.actual_cost_export.body.properties.dataOverwriteBehavior == "OverwritePreviousReport" &&
      azapi_resource.actual_cost_export.body.properties.definition.type == "ActualCost" &&
      azapi_resource.actual_cost_export.body.properties.schedule.recurrence == "Daily" &&
      azapi_resource.actual_cost_export.body.properties.deliveryInfo.destination.container == "exportcontainer" &&
      azapi_resource.actual_cost_export.body.properties.deliveryInfo.destination.rootFolderPath == "exportfiles"
    )
    error_message = "ActualCost export settings do not match DoiT delivery requirements."
  }

  assert {
    condition     = length(azapi_resource_action.run_actual_cost_export) == 1 && azapi_resource_action.run_actual_cost_export[0].when == "apply"
    error_message = "Expected initial ActualCost export run trigger with when = apply by default."
  }

  assert {
    condition     = length(azapi_resource.focus_cost_export) == 0 && output.focus_cost_export_name == null
    error_message = "Expected FocusCost export to be disabled by default."
  }
}

run "enables_focus_cost_export_and_skips_initial_run" {
  command = apply

  variables {
    enable_focus_cost_export = true
    trigger_initial_run      = false
  }

  assert {
    condition = (
      length(azapi_resource.focus_cost_export) == 1 &&
      azapi_resource.focus_cost_export[0].name == "DoiT-FocusCostExport" &&
      azapi_resource.focus_cost_export[0].body.properties.definition.type == "FocusCost" &&
      azapi_resource.focus_cost_export[0].body.properties.partitionData == true &&
      azapi_resource.focus_cost_export[0].body.properties.format == "Csv" &&
      azapi_resource.focus_cost_export[0].body.properties.compressionMode == "None" &&
      azapi_resource.focus_cost_export[0].body.properties.dataOverwriteBehavior == "OverwritePreviousReport" &&
      output.focus_cost_export_name == "DoiT-FocusCostExport"
    )
    error_message = "Expected FocusCost export to be created with Csv/None/OverwritePreviousReport settings."
  }

  assert {
    condition     = length(azapi_resource_action.run_actual_cost_export) == 0 && length(azapi_resource_action.run_focus_cost_export) == 0
    error_message = "Expected no export run triggers when trigger_initial_run is false."
  }
}

run "reuses_existing_rg_and_storage_without_lighthouse" {
  command = apply

  variables {
    create_resource_group        = false
    resource_group_name          = "existing-rg"
    create_storage_account       = false
    storage_account_name         = "existingacct1"
    manage_lighthouse_delegation = false
    export_scope                 = "/providers/Microsoft.Management/managementGroups/mg-billing"
  }

  assert {
    condition = (
      length(azurerm_resource_group.this) == 0 &&
      length(azurerm_storage_account.this) == 0 &&
      length(azurerm_storage_management_policy.this) == 0 &&
      length(azurerm_lighthouse_definition.this) == 0 &&
      length(azurerm_lighthouse_assignment.this) == 0 &&
      output.lighthouse_definition_id == null &&
      output.lighthouse_assignment_id == null &&
      output.resource_group_name == "existing-rg" &&
      output.storage_account_name == "existingacct1" &&
      azapi_resource.actual_cost_export.parent_id == "/providers/Microsoft.Management/managementGroups/mg-billing"
    )
    error_message = "Expected existing RG/storage lookup, no Lighthouse resources, and custom export_scope."
  }
}

run "supports_payg_dataset_version_billing_account_scope_and_null_tags_default" {
  command = apply

  variables {
    actual_cost_dataset_version = "2019-11-01"
    export_scope                = "/providers/Microsoft.Billing/billingAccounts/12345678/billingProfiles/ABCD-1234"
    tags                        = null
  }

  assert {
    condition = (
      azapi_resource.actual_cost_export.parent_id == "/providers/Microsoft.Billing/billingAccounts/12345678/billingProfiles/ABCD-1234" &&
      azapi_resource.actual_cost_export.body.properties.definition.dataSet.configuration.dataVersion == "2019-11-01" &&
      azurerm_storage_account.this[0].tags["doit-customer-id"] == "examplecustomer"
    )
    error_message = "Expected PAYG dataset version, billing account scope, and null tags fallback with doit-customer-id preserved."
  }
}
