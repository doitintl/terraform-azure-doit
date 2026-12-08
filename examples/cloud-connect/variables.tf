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
