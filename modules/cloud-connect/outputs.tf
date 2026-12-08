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
  value       = var.doit_application_id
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
