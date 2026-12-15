terraform {
  required_version = ">= 1.7"

  required_providers {
    doit = {
      source  = "doitintl/doit"
      version = ">= 1.14.0"
    }
  }
}

variable "tenant_id" {
  type = string
}

variable "management_group_id" {
  type = string
}

variable "features" {
  type = set(string)
}

variable "policy_version" {
  type = string
}

data "doit_cloudconnect_v2_azure_requirements" "this" {
  tenant_id           = var.tenant_id
  management_group_id = var.management_group_id
  feature_ids         = var.features
  policy_version      = var.policy_version
}

output "requirements" {
  value = data.doit_cloudconnect_v2_azure_requirements.this
}
