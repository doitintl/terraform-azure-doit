module "billing_export" {
  source = "../../modules/billing-export"

  location                 = var.location
  enable_focus_cost_export = true
}
