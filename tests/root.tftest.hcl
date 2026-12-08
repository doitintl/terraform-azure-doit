mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      subscription_id = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
      tenant_id       = "11111111-1111-4111-8111-111111111111"
      client_id       = "22222222-2222-4222-8222-222222222222"
      object_id       = "33333333-3333-4333-8333-333333333333"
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

mock_provider "azuread" {
  mock_resource "azuread_service_principal" {
    defaults = {
      object_id = "44444444-4444-4444-8444-444444444444"
    }
  }
}

run "skips_both_submodules_when_null" {
  command = apply

  assert {
    condition     = output.billing_export == null && output.cloud_connect == null
    error_message = "Expected both outputs to be null when neither submodule is configured."
  }
}

run "provisions_both_submodules_with_optional_defaults" {
  command = apply

  variables {
    billing_export = {
      doit_customer_id     = "examplecustomer"
      storage_account_name = "examplecustomer1"
      location             = "eastus"
    }
    cloud_connect = {
      management_group_id = "mg-finops"
      doit_application_id = "00000000-0000-4000-8000-000000000001"
      customer_binding    = "doit-cloud-connect:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    }
  }

  assert {
    condition = (
      output.billing_export != null &&
      output.billing_export.storage_account_name == "examplecustomer1" &&
      output.billing_export.container_name == "exportcontainer" &&
      output.cloud_connect != null &&
      output.cloud_connect.service_principal_object_id == "44444444-4444-4444-8444-444444444444" &&
      output.cloud_connect.enabled_features == tolist(["advisor"])
    )
    error_message = "Expected root module to wire both submodules and apply optional object defaults."
  }
}

run "rejects_conflicting_cloud_connect_sp_inputs" {
  command = plan

  variables {
    cloud_connect = {
      management_group_id         = "mg-finops"
      doit_application_id         = "00000000-0000-4000-8000-000000000001"
      customer_binding            = "doit-cloud-connect:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
      create_service_principal    = true
      service_principal_object_id = "66666666-6666-4666-8666-666666666666"
    }
  }

  expect_failures = [var.cloud_connect]
}

run "rejects_conflicting_billing_export_rg_and_storage_flags" {
  command = plan

  variables {
    billing_export = {
      doit_customer_id       = "examplecustomer"
      storage_account_name   = "examplecustomer1"
      location               = "eastus"
      create_resource_group  = true
      create_storage_account = false
    }
  }

  expect_failures = [var.billing_export]
}
