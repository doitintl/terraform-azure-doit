variable "management_group_id" {
  description = "Azure management group ID (not display name) where DoiT Cloud Connect role assignments are created."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._()-]{1,90}$", var.management_group_id))
    error_message = "management_group_id must be 1 to 90 valid Azure management group ID characters."
  }
}

variable "doit_application_id" {
  description = "DoiT multi-tenant Microsoft Entra application (client) UUID returned by POST /onboarding/v2/cloud-connect/azure/requirements."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.doit_application_id))
    error_message = "doit_application_id must be a valid UUID."
  }
}

variable "customer_binding" {
  description = "Customer-specific binding marker returned by POST /onboarding/v2/cloud-connect/azure/requirements (identity.customerBinding), written to each role assignment description."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^doit-cloud-connect:[0-9a-f]{64}$", var.customer_binding))
    error_message = "customer_binding must match ^doit-cloud-connect:[0-9a-f]{64}$."
  }
}

variable "features" {
  description = "Set of DoiT Azure Cloud Connect management-group feature IDs to grant roles for."
  type        = set(string)
  default     = ["advisor"]
  nullable    = false

  validation {
    condition     = length(var.features) > 0
    error_message = "features must include at least one Azure Cloud Connect feature ID."
  }

  validation {
    condition = alltrue([
      for f in var.features : contains([
        "advisor",
        "advisor-cost",
        "fsk8s-core",
        "composer",
        "cloud-diagrams",
        "attribute",
      ], f)
    ])
    error_message = "Each feature must be one of: advisor, advisor-cost, fsk8s-core, composer, cloud-diagrams, attribute."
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
