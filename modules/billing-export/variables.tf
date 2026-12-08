variable "doit_customer_id" {
  description = "DoiT customer identifier written to the required doit-customer-id storage account ownership tag."
  type        = string
  nullable    = false

  validation {
    condition     = length(trimspace(var.doit_customer_id)) > 0
    error_message = "doit_customer_id must not be empty."
  }
}

variable "storage_account_name" {
  description = "Globally unique Azure storage account name (3-24 lowercase alphanumeric characters). Set explicitly rather than reading dynamically from requirements so repeated applies do not recreate the storage account."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3 to 24 lowercase alphanumeric characters."
  }
}

variable "location" {
  description = "Azure region for the resource group and storage account when created by this module."
  type        = string
  nullable    = false

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

variable "subscription_id" {
  description = "Azure subscription UUID holding the export resource group and storage account. Defaults to the subscription configured on the azurerm provider."
  type        = string
  default     = null

  validation {
    condition     = var.subscription_id == null ? true : can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid Azure subscription UUID."
  }
}

variable "create_resource_group" {
  description = "Whether to create the resource group holding the billing export storage account. Set to false to use an existing resource group."
  type        = bool
  default     = true
  nullable    = false
}

variable "resource_group_name" {
  description = "Azure resource group name holding the billing export storage account."
  type        = string
  default     = "doit-billing-data-export"
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._()-]{1,90}$", var.resource_group_name))
    error_message = "resource_group_name must be 1 to 90 valid Azure resource group name characters."
  }
}

variable "create_storage_account" {
  description = "Whether to create the billing export storage account and its blob lifecycle policy. Set to false to use an existing storage account that already carries the doit-customer-id tag."
  type        = bool
  default     = true
  nullable    = false
}

variable "storage_account_replication_type" {
  description = "Replication type for the created Azure storage account."
  type        = string
  default     = "LRS"
  nullable    = false

  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.storage_account_replication_type)
    error_message = "storage_account_replication_type must be one of LRS, GRS, RAGRS, ZRS, GZRS, or RAGZRS."
  }
}

variable "container_name" {
  description = "Blob container name receiving Cost Management exports."
  type        = string
  default     = "exportcontainer"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]{1,61}[a-z0-9])$", var.container_name))
    error_message = "container_name must be 3 to 63 lowercase alphanumeric characters or hyphens, starting and ending with an alphanumeric character."
  }
}

variable "directory_prefix" {
  description = "Root folder prefix inside the blob container scanned by DoiT for Cost Management export manifests (no leading or trailing slash)."
  type        = string
  default     = "exportfiles"
  nullable    = false

  validation {
    condition     = length(var.directory_prefix) <= 256 && can(regex("^[^/\\s](?:[^\\s]*[^/\\s])?$", var.directory_prefix))
    error_message = "directory_prefix must be 1 to 256 characters with no whitespace or leading/trailing slashes."
  }
}

variable "blob_retention_days" {
  description = "Number of days after modification before exported block blobs are deleted by the storage lifecycle policy. Only applies when create_storage_account is true."
  type        = number
  default     = 2
  nullable    = false

  validation {
    condition     = var.blob_retention_days >= 1 && floor(var.blob_retention_days) == var.blob_retention_days
    error_message = "blob_retention_days must be an integer greater than or equal to 1."
  }
}

variable "manage_lighthouse_delegation" {
  description = "Whether to create the Azure Lighthouse registration definition and resource-group assignment granting DoiT access to the billing export storage account."
  type        = bool
  default     = true
  nullable    = false
}

variable "lighthouse_managing_tenant_id" {
  description = "DoiT Microsoft Entra managing tenant UUID for Azure Lighthouse delegation."
  type        = string
  default     = "5c0d2242-8740-49a1-9284-8dbb6365df6e"
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.lighthouse_managing_tenant_id))
    error_message = "lighthouse_managing_tenant_id must be a valid UUID."
  }
}

variable "lighthouse_offer_name" {
  description = "Azure Lighthouse registration definition offer name."
  type        = string
  default     = "Doit billing data export"
  nullable    = false

  validation {
    condition     = length(trimspace(var.lighthouse_offer_name)) > 0
    error_message = "lighthouse_offer_name must not be empty."
  }
}

variable "lighthouse_principal_id" {
  description = "DoiT Microsoft Entra principal UUID granted access via Azure Lighthouse."
  type        = string
  default     = "d9dad54d-c5fe-444e-84e7-0a29db9c857d"
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.lighthouse_principal_id))
    error_message = "lighthouse_principal_id must be a valid UUID."
  }
}

variable "export_scope" {
  description = "Azure resource scope for the Cost Management exports (for example a subscription, management group, or billing account scope). Defaults to /subscriptions/<subscription_id>."
  type        = string
  default     = null

  validation {
    condition     = var.export_scope == null ? true : can(regex("^/(?i:subscriptions/[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}(?:/resourceGroups/[A-Za-z0-9._()-]{1,90})?|providers/Microsoft\\.Management/managementGroups/[A-Za-z0-9._()-]{1,90}|providers/Microsoft\\.Billing/billingAccounts/[^\\s/]+(?:/[^\\s/]+)*)$", var.export_scope))
    error_message = "export_scope must be a valid Azure subscription, resource group, management group, or billing account scope without a trailing slash."
  }
}

variable "actual_cost_export_name" {
  description = "Name of the required daily ActualCost Cost Management export."
  type        = string
  default     = "DoiT-BillingDataExport"
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{1,64}$", var.actual_cost_export_name))
    error_message = "actual_cost_export_name must be 1 to 64 alphanumeric, dot, underscore, or hyphen characters."
  }
}

variable "actual_cost_dataset_version" {
  description = "Dataset version for the ActualCost export (for example 2021-10-01 for EA/MCA or 2019-11-01 for Pay-As-You-Go)."
  type        = string
  default     = "2021-10-01"
  nullable    = false

  validation {
    condition     = length(trimspace(var.actual_cost_dataset_version)) > 0
    error_message = "actual_cost_dataset_version must not be empty."
  }
}

variable "enable_focus_cost_export" {
  description = "Whether to also create a daily FocusCost export in the same container and prefix so DoiT can enable amortized cost ingestion."
  type        = bool
  default     = false
  nullable    = false
}

variable "focus_cost_export_name" {
  description = "Name of the optional daily FocusCost Cost Management export."
  type        = string
  default     = "DoiT-FocusCostExport"
  nullable    = false

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{1,64}$", var.focus_cost_export_name))
    error_message = "focus_cost_export_name must be 1 to 64 alphanumeric, dot, underscore, or hyphen characters."
  }
}

variable "focus_cost_dataset_version" {
  description = "Dataset version for the optional FocusCost export."
  type        = string
  default     = "1.0"
  nullable    = false

  validation {
    condition     = length(trimspace(var.focus_cost_dataset_version)) > 0
    error_message = "focus_cost_dataset_version must not be empty."
  }
}

variable "export_recurrence_start_date" {
  description = "RFC 3339 UTC start timestamp for the daily Cost Management export schedule."
  type        = string
  default     = "2025-01-01T00:00:00Z"
  nullable    = false

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$", var.export_recurrence_start_date)) && can(timecmp(var.export_recurrence_start_date, "1970-01-01T00:00:00Z"))
    error_message = "export_recurrence_start_date must be a valid RFC 3339 UTC timestamp (YYYY-MM-DDTHH:MM:SSZ)."
  }
}

variable "export_recurrence_end_date" {
  description = "RFC 3339 UTC end timestamp for the daily Cost Management export schedule."
  type        = string
  default     = "2050-12-31T00:00:00Z"
  nullable    = false

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$", var.export_recurrence_end_date)) && can(timecmp(var.export_recurrence_end_date, "1970-01-01T00:00:00Z"))
    error_message = "export_recurrence_end_date must be a valid RFC 3339 UTC timestamp (YYYY-MM-DDTHH:MM:SSZ)."
  }
}

variable "trigger_initial_run" {
  description = "Whether to trigger an immediate Cost Management export execution after creation so manifest.json is written before DoiT billing registration."
  type        = bool
  default     = true
  nullable    = false
}

variable "tags" {
  description = "Tags applied to created Azure resources. The required doit-customer-id tag is always merged onto the storage account."
  type        = map(string)
  default     = {}
  nullable    = false
}
