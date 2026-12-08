mock_provider "azurerm" {}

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

variables {
  management_group_id = "mg-finops"
  doit_application_id = "00000000-0000-4000-8000-000000000001"
  customer_binding    = "doit-cloud-connect:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}

run "default_creates_sp_and_reader_role_with_customer_binding" {
  command = apply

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
      azurerm_role_assignment.management_group["acdd72a7-3385-48ef-bd42-f606fba81ae7"].description == var.customer_binding
    )
    error_message = "Expected a single Reader role assignment at management group scope with customer_binding description."
  }
}

run "deduplicates_shared_reader_roles_across_features" {
  command = apply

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
    error_message = "Expected 6 features to deduplicate into 3 built-in roles (Reader, Cost Management Reader, Monitoring Reader)."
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

run "uses_explicit_sp_object_id_without_directory_calls" {
  command = apply

  variables {
    create_service_principal    = false
    service_principal_object_id = "66666666-6666-4666-8666-666666666666"
  }

  assert {
    condition     = length(azuread_service_principal.doit) == 0 && length(data.azuread_service_principal.existing) == 0 && output.service_principal_object_id == "66666666-6666-4666-8666-666666666666"
    error_message = "Expected explicit service_principal_object_id to bypass azuread resource and data source."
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
