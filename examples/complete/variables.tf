variable "doit_customer_id" {
  description = "DoiT customer identifier for the required doit-customer-id storage account tag."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique Azure storage account name (3-24 lowercase alphanumeric characters)."
  type        = string
}

variable "location" {
  description = "Azure region for the billing export resource group and storage account."
  type        = string
  default     = "eastus"
}

variable "management_group_id" {
  description = "Azure management group ID to connect to DoiT Cloud Connect."
  type        = string
}

variable "doit_application_id" {
  description = "DoiT multi-tenant Microsoft Entra application UUID from Cloud Connect requirements."
  type        = string
}

variable "customer_binding" {
  description = "Customer-specific binding marker from Cloud Connect requirements."
  type        = string
}
