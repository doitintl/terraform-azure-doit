variable "management_group_id" {
  description = "Azure management group ID (not display name) where DoiT Cloud Connect role assignments are created."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._()-]{1,90}$", var.management_group_id))
    error_message = "management_group_id must be 1 to 90 valid Azure management group ID characters."
  }
}

variable "tenant_id" {
  description = "Microsoft Entra tenant UUID holding the management group. Defaults to the tenant configured on the azurerm provider."
  type        = string
  default     = null

  validation {
    condition     = var.tenant_id == null ? true : can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "tenant_id must be null or a valid Microsoft Entra tenant UUID."
  }
}

variable "doit_application_id" {
  description = "Optional override for DoiT's multi-tenant Microsoft Entra application (client) UUID. Defaults to identity.application_id returned by data.doit_cloudconnect_v2_azure_requirements."
  type        = string
  default     = null

  validation {
    condition     = var.doit_application_id == null ? true : can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.doit_application_id))
    error_message = "doit_application_id must be null or a valid UUID."
  }
}

variable "customer_binding" {
  description = "Optional override for the customer-specific binding marker written to each role assignment description. Defaults to identity.customer_binding returned by data.doit_cloudconnect_v2_azure_requirements."
  type        = string
  default     = null

  validation {
    condition     = var.customer_binding == null ? true : can(regex("^doit-cloud-connect:[0-9a-f]{64}$", var.customer_binding))
    error_message = "customer_binding must be null or match ^doit-cloud-connect:[0-9a-f]{64}$."
  }
}

variable "features" {
  description = "Set of DoiT Azure Cloud Connect management-group feature IDs to enable and grant roles for."
  type        = set(string)
  default     = ["advisor"]
  nullable    = false

  validation {
    condition     = length(var.features) > 0
    error_message = "features must include at least one Azure Cloud Connect feature ID."
  }

  validation {
    condition     = !contains(var.features, "core")
    error_message = "core is not a valid Azure Cloud Connect feature ID."
  }

  validation {
    condition     = alltrue([for f in var.features : length(trimspace(f)) > 0])
    error_message = "Each feature ID in features must be a non-empty string."
  }
}

variable "policy_version" {
  description = "Immutable DoiT Cloud Connect policy snapshot version (YYYY-MM-DD) used to keep resolved Azure built-in roles stable across runs. Set to null to track the latest published snapshot."
  type        = string
  default     = "2026-12-01"

  validation {
    condition     = var.policy_version == null ? true : can(regex("^\\d{4}-\\d{2}-\\d{2}$", var.policy_version))
    error_message = "policy_version must be null or a date formatted as YYYY-MM-DD."
  }
}

variable "create_service_principal" {
  description = "Whether to provision DoiT's Enterprise Application service principal in the Microsoft Entra tenant. Set to false if it already exists or directory writes are managed outside Terraform."
  type        = bool
  default     = true
  nullable    = false
}

variable "service_principal_object_id" {
  description = "Optional object ID of an existing DoiT service principal in the tenant when create_service_principal is false. When null, the module looks it up by doit_application_id."
  type        = string
  default     = null

  validation {
    condition     = var.service_principal_object_id == null ? true : can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.service_principal_object_id))
    error_message = "service_principal_object_id must be a valid UUID."
  }
}

variable "register_with_doit" {
  description = "Whether to register the Azure management group in DoiT using doit_cloudconnect_v2_azure_management_group after assigning the required roles."
  type        = bool
  default     = true
  nullable    = false
}
