variable "billing_export" {
  description = "Configuration for the Azure billing data export submodule. Set to null to skip billing export provisioning."
  type = object({
    location                         = string
    doit_customer_id                 = optional(string)
    storage_account_name             = optional(string)
    subscription_id                  = optional(string)
    create_resource_group            = optional(bool, true)
    resource_group_name              = optional(string)
    create_storage_account           = optional(bool, true)
    storage_account_replication_type = optional(string, "LRS")
    container_name                   = optional(string)
    directory_prefix                 = optional(string)
    blob_retention_days              = optional(number)
    manage_lighthouse_delegation     = optional(bool, true)
    lighthouse_managing_tenant_id    = optional(string)
    lighthouse_offer_name            = optional(string)
    lighthouse_principal_id          = optional(string)
    export_scope                     = optional(string)
    actual_cost_export_name          = optional(string, "DoiT-BillingDataExport")
    actual_cost_dataset_version      = optional(string, "2021-10-01")
    enable_focus_cost_export         = optional(bool, false)
    focus_cost_export_name           = optional(string, "DoiT-FocusCostExport")
    focus_cost_dataset_version       = optional(string, "1.0")
    export_recurrence_start_date     = optional(string, "2025-01-01T00:00:00Z")
    export_recurrence_end_date       = optional(string, "2050-12-31T00:00:00Z")
    trigger_initial_run              = optional(bool, true)
    register_with_doit               = optional(bool, true)
    tags                             = optional(map(string), {})
  })
  default = null

  validation {
    condition     = var.billing_export == null ? true : !(var.billing_export.create_resource_group && !var.billing_export.create_storage_account)
    error_message = "billing_export.create_resource_group must be false when billing_export.create_storage_account is false."
  }

  validation {
    condition     = var.billing_export == null ? true : (var.billing_export.create_storage_account || var.billing_export.storage_account_name != null)
    error_message = "billing_export.storage_account_name must be set when billing_export.create_storage_account is false."
  }

  validation {
    condition     = var.billing_export == null ? true : (!var.billing_export.enable_focus_cost_export || lower(var.billing_export.focus_cost_export_name) != lower(var.billing_export.actual_cost_export_name))
    error_message = "billing_export.focus_cost_export_name must differ from billing_export.actual_cost_export_name when billing_export.enable_focus_cost_export is true."
  }

  validation {
    condition     = var.billing_export == null ? true : try(timecmp(var.billing_export.export_recurrence_start_date, var.billing_export.export_recurrence_end_date) < 0, false)
    error_message = "billing_export.export_recurrence_start_date must be a valid RFC 3339 timestamp earlier than billing_export.export_recurrence_end_date."
  }
}

variable "cloud_connect" {
  description = "Configuration for the Azure Cloud Connect management-group submodule. Set to null to skip Cloud Connect RBAC provisioning."
  type = object({
    management_group_id         = string
    tenant_id                   = optional(string)
    doit_application_id         = optional(string)
    customer_binding            = optional(string)
    features                    = optional(set(string), ["advisor"])
    policy_version              = optional(string, "2026-12-01")
    create_service_principal    = optional(bool, true)
    service_principal_object_id = optional(string)
    register_with_doit          = optional(bool, true)
  })
  default = null

  validation {
    condition     = var.cloud_connect == null ? true : !(var.cloud_connect.create_service_principal && var.cloud_connect.service_principal_object_id != null)
    error_message = "cloud_connect.service_principal_object_id must be null when cloud_connect.create_service_principal is true."
  }
}
