mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      subscription_id = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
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
}

mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/providers/Microsoft.CostManagement/exports/DoiT-BillingDataExport"
    }
  }
}

# Terraform provider mocks cannot populate nested lists of objects.
override_module {
  target = module.requirements
  outputs = {
    requirements = {
      storage_account_name = "examplecustomer"
      required_storage_account_tags = {
        "doit-customer-id" = "examplecustomer"
      }
      defaults = {
        resource_group      = "doit-billing-data-export"
        container           = "exportcontainer"
        directory_prefix    = "exportfiles"
        blob_retention_days = 2
      }
      export_settings = {
        file_format             = "Csv"
        compression_mode        = "None"
        data_overwrite_behavior = "OverwritePreviousReport"
        recurrence              = "Daily"
        required_export_type    = "ActualCost"
        optional_export_types   = ["FocusCost"]
      }
      lighthouse = {
        managed_by_tenant_id = "5c0d2242-8740-49a1-9284-8dbb6365df6e"
        msp_offer_name       = "Doit billing data export"
        authorizations = [
          {
            display_name       = "Contributor role"
            principal_id       = "d9dad54d-c5fe-444e-84e7-0a29db9c857d"
            role_definition_id = "b24988ac-6180-42a0-ab88-20f7382dd24c"
          },
        ]
      }
    }
  }
}

mock_provider "doit" {}

variables {
  location = "eastus"
}

run "rejects_uppercase_storage_account_name" {
  command = plan

  variables {
    storage_account_name = "InvalidUpper1"
  }

  expect_failures = [var.storage_account_name]
}

run "rejects_empty_doit_customer_id_override" {
  command = plan

  variables {
    doit_customer_id = "   "
  }

  expect_failures = [var.doit_customer_id]
}

run "rejects_leading_slash_directory_prefix" {
  command = plan

  variables {
    directory_prefix = "/exportfiles"
  }

  expect_failures = [var.directory_prefix]
}

run "rejects_invalid_container_name" {
  command = plan

  variables {
    container_name = "-bad-container-"
  }

  expect_failures = [var.container_name]
}

run "rejects_zero_blob_retention_days" {
  command = plan

  variables {
    blob_retention_days = 0
  }

  expect_failures = [var.blob_retention_days]
}

run "rejects_invalid_subscription_id" {
  command = plan

  variables {
    subscription_id = "not-a-uuid"
  }

  expect_failures = [var.subscription_id]
}

run "rejects_create_rg_with_existing_storage_account" {
  command = plan

  variables {
    create_resource_group  = true
    create_storage_account = false
    storage_account_name   = "existingacct1"
  }

  expect_failures = [data.azurerm_storage_account.existing]
}

run "rejects_existing_storage_account_without_name" {
  command = plan

  variables {
    create_resource_group  = false
    create_storage_account = false
    storage_account_name   = null
  }

  expect_failures = [data.azurerm_storage_account.existing]
}

run "rejects_duplicate_focus_and_actual_export_names_case_insensitive" {
  command = plan

  variables {
    enable_focus_cost_export = true
    actual_cost_export_name  = "DoiT-Export"
    focus_cost_export_name   = "doit-export"
  }

  expect_failures = [azapi_resource.focus_cost_export]
}

run "rejects_recurrence_end_before_start" {
  command = plan

  variables {
    export_recurrence_start_date = "2026-01-01T00:00:00Z"
    export_recurrence_end_date   = "2025-01-01T00:00:00Z"
  }

  expect_failures = [azapi_resource.actual_cost_export]
}

run "rejects_invalid_calendar_recurrence_date" {
  command = plan

  variables {
    export_recurrence_start_date = "2025-13-45T99:99:99Z"
  }

  expect_failures = [var.export_recurrence_start_date]
}

run "rejects_export_scope_with_trailing_slash" {
  command = plan

  variables {
    export_scope = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/"
  }

  expect_failures = [var.export_scope]
}

run "rejects_export_scope_root_slash" {
  command = plan

  variables {
    export_scope = "/"
  }

  expect_failures = [var.export_scope]
}

run "rejects_empty_actual_cost_dataset_version" {
  command = plan

  variables {
    actual_cost_dataset_version = "   "
  }

  expect_failures = [var.actual_cost_dataset_version]
}

run "rejects_overlong_directory_prefix" {
  command = plan

  variables {
    directory_prefix = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  expect_failures = [var.directory_prefix]
}
