mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      subscription_id = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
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

variables {
  doit_customer_id     = "examplecustomer"
  storage_account_name = "examplecustomer1"
  location             = "eastus"
}

run "rejects_uppercase_storage_account_name" {
  command = plan

  variables {
    storage_account_name = "InvalidUpper1"
  }

  expect_failures = [var.storage_account_name]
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
