output "tenant_id" {
  description = "Normalized lowercase Microsoft Entra tenant UUID holding the management group."
  value       = local.tenant_id
}

output "management_group_id" {
  description = "Azure management group ID where Cloud Connect roles were assigned."
  value       = var.management_group_id
}

output "management_group_scope" {
  description = "Full Azure management group scope path."
  value       = local.management_group_scope
}

output "doit_application_id" {
  description = "DoiT multi-tenant Microsoft Entra application (client) UUID."
  value       = local.doit_application_id
}

output "customer_binding" {
  description = "Customer-specific binding marker written to each management-group role assignment description."
  value       = local.customer_binding
}

output "policy_version" {
  description = "Resolved DoiT Cloud Connect policy snapshot version used to determine required Azure roles."
  value       = local.requirements.policy_version
}

output "service_principal_object_id" {
  description = "Object ID of the DoiT service principal in the Microsoft Entra tenant."
  value       = local.service_principal_object_id
}

output "enabled_features" {
  description = "Sorted list of Azure Cloud Connect feature IDs granted by this module."
  value       = sort(tolist(var.features))
}

output "assigned_role_definition_ids" {
  description = "Sorted list of deduplicated Azure built-in role definition UUIDs assigned at the management group."
  value       = sort(tolist(local.required_role_definition_ids))
}

output "role_assignment_ids" {
  description = "Map of Azure role definition UUID to created azurerm_role_assignment resource ID."
  value = {
    for role_id, assignment in azurerm_role_assignment.management_group : role_id => assignment.id
  }
}

output "doit_connection_id" {
  description = "ID of the registered DoiT Cloud Connect Azure management group connection, or null when register_with_doit is false."
  value       = var.register_with_doit ? doit_cloudconnect_v2_azure_management_group.this[0].id : null
}

output "doit_binding_id" {
  description = "Binding key of the registered DoiT Cloud Connect Azure management group connection, or null when register_with_doit is false."
  value       = var.register_with_doit ? doit_cloudconnect_v2_azure_management_group.this[0].binding_id : null
}

output "doit_registration_status" {
  description = "Registration status of the DoiT Cloud Connect Azure management group connection, or null when register_with_doit is false."
  value       = var.register_with_doit ? try(doit_cloudconnect_v2_azure_management_group.this[0].registration.status, null) : null
}
