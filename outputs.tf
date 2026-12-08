output "billing_export" {
  description = "Outputs from the Azure billing export submodule, or null when billing_export is not configured."
  value       = var.billing_export != null ? module.billing_export[0] : null
}

output "cloud_connect" {
  description = "Outputs from the Azure Cloud Connect submodule, or null when cloud_connect is not configured."
  value       = var.cloud_connect != null ? module.cloud_connect[0] : null
}
