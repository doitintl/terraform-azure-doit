output "subscription_id" {
  description = "Normalized lowercase Azure subscription UUID holding the export storage account."
  value       = local.subscription_id
}

output "resource_group_name" {
  description = "Azure resource group name holding the billing export storage account."
  value       = local.resource_group_name
}

output "resource_group_id" {
  description = "Azure resource ID of the resource group holding the billing export storage account."
  value       = local.resource_group_id
}

output "storage_account_name" {
  description = "Azure storage account name receiving Cost Management exports."
  value       = local.storage_account_name
}

output "storage_account_id" {
  description = "Azure resource ID of the storage account receiving Cost Management exports."
  value       = local.storage_account_id
}

output "container_name" {
  description = "Blob container name receiving Cost Management exports."
  value       = azurerm_storage_container.this.name
}

output "directory_prefix" {
  description = "Root folder prefix inside the blob container scanned by DoiT."
  value       = var.directory_prefix
}

output "actual_cost_export_name" {
  description = "Name of the ActualCost Cost Management export."
  value       = azapi_resource.actual_cost_export.name
}

output "actual_cost_export_id" {
  description = "Azure resource ID of the ActualCost Cost Management export."
  value       = azapi_resource.actual_cost_export.id
}

output "focus_cost_export_name" {
  description = "Name of the optional FocusCost Cost Management export, or null when disabled."
  value       = var.enable_focus_cost_export ? azapi_resource.focus_cost_export[0].name : null
}

output "focus_cost_export_id" {
  description = "Azure resource ID of the optional FocusCost Cost Management export, or null when disabled."
  value       = var.enable_focus_cost_export ? azapi_resource.focus_cost_export[0].id : null
}

output "lighthouse_definition_id" {
  description = "Azure resource ID of the Lighthouse registration definition, or null when manage_lighthouse_delegation is false."
  value       = var.manage_lighthouse_delegation ? azurerm_lighthouse_definition.this[0].id : null
}

output "lighthouse_assignment_id" {
  description = "Azure resource ID of the Lighthouse registration assignment on the export resource group, or null when manage_lighthouse_delegation is false."
  value       = var.manage_lighthouse_delegation ? azurerm_lighthouse_assignment.this[0].id : null
}
