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
