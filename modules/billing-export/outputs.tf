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
  value       = local.directory_prefix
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

output "doit_billing_connection_id" {
  description = "ID of the registered DoiT Azure billing subscription connection, or null when register_with_doit is false."
  value       = var.register_with_doit ? doit_billing_v2_azure_subscription.this[0].id : null
}

output "doit_billing_directory" {
  description = "Discovered ActualCost export directory ingested by DoiT, or null when register_with_doit is false."
  value       = var.register_with_doit ? doit_billing_v2_azure_subscription.this[0].directory : null
}

output "doit_billing_focus_directory" {
  description = "Discovered FocusCost export directory ingested by DoiT for amortized costs, or null when none or register_with_doit is false."
  value       = var.register_with_doit ? doit_billing_v2_azure_subscription.this[0].focus_directory : null
}

output "amortized_cost_enabled" {
  description = "Whether DoiT ingests amortized costs for this subscription, or null when register_with_doit is false."
  value       = var.register_with_doit ? doit_billing_v2_azure_subscription.this[0].amortized_cost_enabled : null
}

output "is_billing_ingested" {
  description = "Whether DoiT's daily billing import has ingested exports from the current location, or null when register_with_doit is false."
  value       = var.register_with_doit ? doit_billing_v2_azure_subscription.this[0].is_billing_ingested : null
}
