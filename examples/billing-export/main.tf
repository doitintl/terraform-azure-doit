module "billing_export" {
  source = "../../modules/billing-export"

  doit_customer_id         = var.doit_customer_id
  storage_account_name     = var.storage_account_name
  location                 = var.location
  enable_focus_cost_export = true
}
