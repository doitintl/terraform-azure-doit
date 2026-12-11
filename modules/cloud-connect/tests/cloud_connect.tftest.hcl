mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      subscription_id = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
      tenant_id       = "11111111-1111-4111-8111-111111111111"
      client_id       = "22222222-2222-4222-8222-222222222222"
      object_id       = "33333333-3333-4333-8333-333333333333"
    }
  }
}

mock_provider "azuread" {
  mock_resource "azuread_service_principal" {
    defaults = {
      object_id = "44444444-4444-4444-8444-444444444444"
    }
  }

  mock_data "azuread_service_principal" {
    defaults = {
      object_id = "55555555-5555-4555-8555-555555555555"
    }
  }
}

mock_provider "doit" {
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

variables {
  management_group_id = "mg-finops"
}

run "default_resolves_requirements_creates_sp_role_and_registers_with_doit" {
  command = apply

  assert {
    condition     = output.tenant_id == "11111111-1111-4111-8111-111111111111" && output.policy_version == "2026-12-01"
    error_message = "Expected tenant_id from azurerm_client_config and default pinned policy_version."
  }

  assert {
    condition     = length(azuread_service_principal.doit) == 1 && output.service_principal_object_id == "44444444-4444-4444-8444-444444444444"
    error_message = "Expected Enterprise Application service principal to be created."
  }

  assert {
    condition = (
      length(azurerm_role_assignment.management_group) == 1 &&
      contains(keys(azurerm_role_assignment.management_group), "acdd72a7-3385-48ef-bd42-f606fba81ae7") &&
      azurerm_role_assignment.management_group["acdd72a7-3385-48ef-bd42-f606fba81ae7"].name == "2742e77f-a8c3-5e52-aed4-7aee462b9836" &&
      azurerm_role_assignment.management_group["acdd72a7-3385-48ef-bd42-f606fba81ae7"].scope == "/providers/Microsoft.Management/managementGroups/mg-finops" &&
      azurerm_role_assignment.management_group["acdd72a7-3385-48ef-bd42-f606fba81ae7"].principal_id == "44444444-4444-4444-8444-444444444444" &&
      azurerm_role_assignment.management_group["acdd72a7-3385-48ef-bd42-f606fba81ae7"].principal_type == "ServicePrincipal" &&
      azurerm_role_assignment.management_group["acdd72a7-3385-48ef-bd42-f606fba81ae7"].description == "doit-cloud-connect:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    )
    error_message = "Expected a single Reader role assignment at management group scope with API-resolved customer_binding description."
  }

  assert {
    condition = (
      length(doit_cloudconnect_v2_azure_management_group.this) == 1 &&
      doit_cloudconnect_v2_azure_management_group.this[0].tenant_id == "11111111-1111-4111-8111-111111111111" &&
      doit_cloudconnect_v2_azure_management_group.this[0].management_group_id == "mg-finops" &&
      output.doit_connection_id == "microsoft-azure-11111111-1111-4111-8111-111111111111" &&
      output.doit_binding_id == "mg-finops" &&
      output.doit_registration_status == "registered"
    )
    error_message = "Expected doit_cloudconnect_v2_azure_management_group to register the management group."
  }
}

run "assigns_all_roles_returned_by_requirements_api" {
  command = apply

  override_data {
    target = data.doit_cloudconnect_v2_azure_requirements.this
    values = {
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
          name               = "Cost Management Reader"
          role_definition_id = "72FAFB9E-0641-4937-9268-A91BFD8191A3"
        },
        {
          name               = "Monitoring Reader"
          role_definition_id = "43d0d8ad-25c7-4714-9337-8ba259a9fe05"
        },
        {
          name               = "Reader"
          role_definition_id = "acdd72a7-3385-48ef-bd42-f606fba81ae7"
        },
      ]
    }
  }

  variables {
    features = ["advisor", "composer", "cloud-diagrams", "fsk8s-core", "advisor-cost", "attribute"]
  }

  assert {
    condition = (
      length(azurerm_role_assignment.management_group) == 3 &&
      output.assigned_role_definition_ids == tolist([
        "43d0d8ad-25c7-4714-9337-8ba259a9fe05",
        "72fafb9e-0641-4937-9268-a91bfd8191a3",
        "acdd72a7-3385-48ef-bd42-f606fba81ae7",
      ])
    )
    error_message = "Expected all API-resolved roles normalized to lowercase UUID keys."
  }
}

run "uses_existing_sp_lookup_when_create_is_false" {
  command = apply

  variables {
    create_service_principal = false
  }

  assert {
    condition     = length(azuread_service_principal.doit) == 0 && length(data.azuread_service_principal.existing) == 1 && output.service_principal_object_id == "55555555-5555-4555-8555-555555555555"
    error_message = "Expected existing service principal lookup when create_service_principal is false and object ID is omitted."
  }
}

run "uses_explicit_sp_object_id_and_skips_doit_registration" {
  command = apply

  variables {
    tenant_id                   = "AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA"
    doit_application_id         = "99999999-9999-4999-8999-999999999999"
    customer_binding            = "doit-cloud-connect:fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210"
    create_service_principal    = false
    service_principal_object_id = "66666666-6666-4666-8666-666666666666"
    register_with_doit          = false
  }

  assert {
    condition = (
      length(azuread_service_principal.doit) == 0 &&
      length(data.azuread_service_principal.existing) == 0 &&
      length(doit_cloudconnect_v2_azure_management_group.this) == 0 &&
      output.tenant_id == "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa" &&
      output.doit_application_id == "99999999-9999-4999-8999-999999999999" &&
      output.customer_binding == "doit-cloud-connect:fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210" &&
      output.service_principal_object_id == "66666666-6666-4666-8666-666666666666" &&
      output.doit_connection_id == null
    )
    error_message = "Expected explicit overrides to apply and DoiT registration to be skipped when register_with_doit is false."
  }
}

run "null_features_falls_back_to_default_advisor" {
  command = apply

  variables {
    features = null
  }

  assert {
    condition = (
      output.enabled_features == tolist(["advisor"]) &&
      output.assigned_role_definition_ids == tolist(["acdd72a7-3385-48ef-bd42-f606fba81ae7"])
    )
    error_message = "Expected null features to fall back to default [\"advisor\"] without function evaluation error."
  }
}
