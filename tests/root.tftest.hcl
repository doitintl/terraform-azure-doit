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
      id = "/subscriptions/aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/resourceGroups/doit-billing-data-export/providers/Microsoft.Storage/storageAccounts/examplecustomer"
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

mock_provider "doit" {
  mock_data "doit_billing_v2_azure_requirements" {
    defaults = {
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
          {
            display_name       = "Managed Services Registration assignment Delete Role"
            principal_id       = "d9dad54d-c5fe-444e-84e7-0a29db9c857d"
            role_definition_id = "91c1777a-f3dc-4fae-b103-61d183457e46"
          },
        ]
      }
    }
  }

  mock_resource "doit_billing_v2_azure_subscription" {
    defaults = {
      id                     = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
      directory              = "exportfiles/DoiT-BillingDataExport"
      focus_directory        = null
      amortized_cost_enabled = false
      is_billing_ingested    = false
    }
  }

  mock_data "doit_cloudconnect_v2_azure_requirements" {
    defaults = {
      identity = {
        application_id             = "00000000-0000-4000-8000-000000000001"
        customer_binding           = "doit-cloud-connect:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
        external_id                = null
        findings                   = []
        impersonation_principal    = null
        impersonation_role         = null
        kind                       = "azure_service_principal"
        role_name                  = null
        service_account_email      = null
        service_account_id         = null
        service_account_project_id = null
        status                     = "ready"
        trusted_principals         = []
      }
      roles = [
        {
          name               = "Reader"
          role_definition_id = "acdd72a7-3385-48ef-bd42-f606fba81ae7"
        },
      ]
    }
  }

  mock_resource "doit_cloudconnect_v2_azure_management_group" {
    defaults = {
      id         = "microsoft-azure-11111111-1111-4111-8111-111111111111"
      binding_id = "mg-finops"
      registration = {
        registration_time = "2026-12-01T00:00:00Z"
        status            = "registered"
      }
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

run "provisions_and_registers_both_submodules_from_requirements" {
  command = apply

  variables {
    billing_export = {
      location = "eastus"
    }
    cloud_connect = {
      management_group_id = "mg-finops"
    }
  }

  assert {
    condition = (
      output.billing_export != null &&
      output.billing_export.storage_account_name == "examplecustomer" &&
      output.billing_export.container_name == "exportcontainer" &&
      output.billing_export.doit_billing_connection_id == "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa" &&
      output.cloud_connect != null &&
      output.cloud_connect.tenant_id == "11111111-1111-4111-8111-111111111111" &&
      output.cloud_connect.service_principal_object_id == "44444444-4444-4444-8444-444444444444" &&
      output.cloud_connect.enabled_features == tolist(["advisor"]) &&
      output.cloud_connect.doit_connection_id == "microsoft-azure-11111111-1111-4111-8111-111111111111"
    )
    error_message = "Expected root module to wire both submodules, resolve requirements from DoiT, and register both connections."
  }
}

run "rejects_conflicting_cloud_connect_sp_inputs" {
  command = plan

  variables {
    cloud_connect = {
      management_group_id         = "mg-finops"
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
      storage_account_name   = "examplecustomer1"
      location               = "eastus"
      create_resource_group  = true
      create_storage_account = false
    }
  }

  expect_failures = [var.billing_export]
}

run "rejects_existing_storage_account_without_name" {
  command = plan

  variables {
    billing_export = {
      location               = "eastus"
      create_resource_group  = false
      create_storage_account = false
    }
  }

  expect_failures = [var.billing_export]
}
