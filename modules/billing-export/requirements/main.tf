terraform {
  required_version = ">= 1.7"

  required_providers {
    doit = {
      source  = "doitintl/doit"
      version = ">= 1.14.0"
    }
  }
}

data "doit_billing_v2_azure_requirements" "this" {}

output "requirements" {
  value = data.doit_billing_v2_azure_requirements.this
}
