module "cloud_connect" {
  source = "../../modules/cloud-connect"

  management_group_id = var.management_group_id
  doit_application_id = var.doit_application_id
  customer_binding    = var.customer_binding
  features            = ["advisor", "advisor-cost", "attribute"]
}
