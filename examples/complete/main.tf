module "doit_azure" {
  source = "../.."

  billing_export = {
    doit_customer_id         = var.doit_customer_id
    storage_account_name     = var.storage_account_name
    location                 = var.location
    enable_focus_cost_export = true
  }

  cloud_connect = {
    management_group_id = var.management_group_id
    doit_application_id = var.doit_application_id
    customer_binding    = var.customer_binding
    features            = ["advisor", "advisor-cost", "attribute"]
  }
}
