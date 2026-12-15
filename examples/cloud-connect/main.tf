module "cloud_connect" {
  source = "../../modules/cloud-connect"

  management_group_id = var.management_group_id
  features            = ["advisor", "advisor-cost", "attribute"]
}
