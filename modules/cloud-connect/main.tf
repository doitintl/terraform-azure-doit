data "azurerm_client_config" "current" {}

data "doit_cloudconnect_v2_azure_requirements" "this" {
  tenant_id           = local.tenant_id
  management_group_id = var.management_group_id
  feature_ids         = var.features
  policy_version      = var.policy_version
}

locals {
  tenant_id              = lower(coalesce(var.tenant_id, data.azurerm_client_config.current.tenant_id))
  management_group_scope = "/providers/Microsoft.Management/managementGroups/${var.management_group_id}"

  requirements        = data.doit_cloudconnect_v2_azure_requirements.this
  doit_application_id = coalesce(var.doit_application_id, local.requirements.identity.application_id)
  customer_binding    = coalesce(var.customer_binding, local.requirements.identity.customer_binding)

  required_role_definition_ids = toset([
    for role in local.requirements.roles : lower(role.role_definition_id)
  ])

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

  client_id = local.doit_application_id

  lifecycle {
    precondition {
      condition     = var.service_principal_object_id == null
      error_message = "service_principal_object_id must be null when create_service_principal is true. Set create_service_principal = false to reuse an existing service principal."
    }
  }
}

data "azuread_service_principal" "existing" {
  count = local.lookup_existing_sp ? 1 : 0

  client_id = local.doit_application_id
}

resource "azurerm_role_assignment" "management_group" {
  for_each = local.required_role_definition_ids

  name               = uuidv5("url", lower("${local.customer_binding}/${local.management_group_scope}/${local.service_principal_object_id}/${each.value}"))
  scope              = local.management_group_scope
  role_definition_id = "/providers/Microsoft.Authorization/roleDefinitions/${each.value}"
  principal_id       = local.service_principal_object_id
  principal_type     = "ServicePrincipal"
  description        = local.customer_binding
}

resource "doit_cloudconnect_v2_azure_management_group" "this" {
  count = var.register_with_doit ? 1 : 0

  tenant_id           = local.tenant_id
  management_group_id = var.management_group_id
  feature_ids         = var.features

  depends_on = [azurerm_role_assignment.management_group]
}
