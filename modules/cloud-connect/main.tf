locals {
  management_group_scope = "/providers/Microsoft.Management/managementGroups/${var.management_group_id}"

  role_definition_ids = {
    reader                 = "acdd72a7-3385-48ef-bd42-f606fba81ae7"
    cost_management_reader = "72fafb9e-0641-4937-9268-a91bfd8191a3"
    monitoring_reader      = "43d0d8ad-25c7-4714-9337-8ba259a9fe05"
  }

  feature_role_map = {
    "advisor"        = [local.role_definition_ids.reader]
    "advisor-cost"   = [local.role_definition_ids.cost_management_reader]
    "fsk8s-core"     = [local.role_definition_ids.reader]
    "composer"       = [local.role_definition_ids.reader]
    "cloud-diagrams" = [local.role_definition_ids.reader]
    "attribute"      = [local.role_definition_ids.monitoring_reader]
  }

  required_role_definition_ids = toset(flatten([
    for feature in var.features : local.feature_role_map[feature]
  ]))

  lookup_existing_sp = !var.create_service_principal && var.service_principal_object_id == null

  service_principal_object_id = (
    var.create_service_principal
    ? azuread_service_principal.doit[0].object_id
    : (
      var.service_principal_object_id != null
      ? var.service_principal_object_id
      : data.azuread_service_principal.existing[0].object_id
    )
  )
}

resource "azuread_service_principal" "doit" {
  count = var.create_service_principal ? 1 : 0

  client_id = var.doit_application_id

  lifecycle {
    precondition {
      condition     = var.service_principal_object_id == null
      error_message = "service_principal_object_id must be null when create_service_principal is true. Set create_service_principal = false to reuse an existing service principal."
    }
  }
}

data "azuread_service_principal" "existing" {
  count = local.lookup_existing_sp ? 1 : 0

  client_id = var.doit_application_id
}

resource "azurerm_role_assignment" "management_group" {
  for_each = local.required_role_definition_ids

  name               = uuidv5("url", lower("${var.customer_binding}/${local.management_group_scope}/${local.service_principal_object_id}/${each.value}"))
  scope              = local.management_group_scope
  role_definition_id = "/providers/Microsoft.Authorization/roleDefinitions/${each.value}"
  principal_id       = local.service_principal_object_id
  principal_type     = "ServicePrincipal"
  description        = var.customer_binding
}
