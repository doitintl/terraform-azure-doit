module "billing_export" {
  source = "./modules/billing-export"
  count  = var.billing_export != null ? 1 : 0

  doit_customer_id                 = var.billing_export.doit_customer_id
  storage_account_name             = var.billing_export.storage_account_name
  location                         = var.billing_export.location
  subscription_id                  = var.billing_export.subscription_id
  create_resource_group            = var.billing_export.create_resource_group
  resource_group_name              = var.billing_export.resource_group_name
  create_storage_account           = var.billing_export.create_storage_account
  storage_account_replication_type = var.billing_export.storage_account_replication_type
  container_name                   = var.billing_export.container_name
  directory_prefix                 = var.billing_export.directory_prefix
  blob_retention_days              = var.billing_export.blob_retention_days
  manage_lighthouse_delegation     = var.billing_export.manage_lighthouse_delegation
  lighthouse_managing_tenant_id    = var.billing_export.lighthouse_managing_tenant_id
  lighthouse_offer_name            = var.billing_export.lighthouse_offer_name
  lighthouse_principal_id          = var.billing_export.lighthouse_principal_id
  export_scope                     = var.billing_export.export_scope
  actual_cost_export_name          = var.billing_export.actual_cost_export_name
  actual_cost_dataset_version      = var.billing_export.actual_cost_dataset_version
  enable_focus_cost_export         = var.billing_export.enable_focus_cost_export
  focus_cost_export_name           = var.billing_export.focus_cost_export_name
  focus_cost_dataset_version       = var.billing_export.focus_cost_dataset_version
  export_recurrence_start_date     = var.billing_export.export_recurrence_start_date
  export_recurrence_end_date       = var.billing_export.export_recurrence_end_date
  trigger_initial_run              = var.billing_export.trigger_initial_run
  tags                             = var.billing_export.tags
}

module "cloud_connect" {
  source = "./modules/cloud-connect"
  count  = var.cloud_connect != null ? 1 : 0

  management_group_id         = var.cloud_connect.management_group_id
  doit_application_id         = var.cloud_connect.doit_application_id
  customer_binding            = var.cloud_connect.customer_binding
  features                    = var.cloud_connect.features
  create_service_principal    = var.cloud_connect.create_service_principal
  service_principal_object_id = var.cloud_connect.service_principal_object_id
}
