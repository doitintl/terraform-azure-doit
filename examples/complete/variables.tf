variable "location" {
  description = "Azure region for the billing export resource group and storage account."
  type        = string
  default     = "eastus"
}

variable "management_group_id" {
  description = "Azure management group ID to connect to DoiT Cloud Connect."
  type        = string
}
