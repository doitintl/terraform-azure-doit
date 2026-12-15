module "doit_azure" {
  source = "../.."

  billing_export = {
    location                 = var.location
    enable_focus_cost_export = true
  }

  cloud_connect = {
    management_group_id = var.management_group_id
    features            = ["advisor", "advisor-cost", "attribute"]
  }
}
