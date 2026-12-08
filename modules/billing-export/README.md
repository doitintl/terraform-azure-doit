# Azure Billing Data Export (`modules/billing-export`)

Provisions Azure resources required by DoiT Cloud Intelligence Azure billing onboarding (`/onboarding/v2/billing/azure/...`):

- Resource group (created by default or reused)
- Storage account (`Standard_LRS`, `StorageV2`, `Hot`, HTTPS-only, TLS 1.2, anonymous blob access disabled via `allow_nested_items_to_be_public = false`) tagged with `doit-customer-id` and a block-blob lifecycle policy deleting blobs after `blob_retention_days` (default `2`)
- Private blob container (`exportcontainer` by default)
- Azure Lighthouse delegation granting DoiT's managing tenant Contributor and Managed Services Registration Assignment Delete Role on the resource group
- Daily `ActualCost` Cost Management export (CSV, uncompressed, `OverwritePreviousReport`, partitioned) and optional daily `FocusCost` export for amortized cost, with optional immediate execution so `manifest.json` exists before registration

## Prerequisites and operational notes

- **Azure resource providers:** Register `Microsoft.Storage`, `Microsoft.ManagedServices` (when `manage_lighthouse_delegation = true`), and `Microsoft.CostManagementExports` on the target subscription before applying.
- **Operator permissions:** The applying identity needs `Owner` (or `Contributor` plus `User Access Administrator` / `Microsoft.ManagedServices/registrationDefinitions/write`, `Microsoft.ManagedServices/registrationAssignments/write`, `Microsoft.CostManagement/exports/write`, and `Microsoft.CostManagement/exports/run/action`) at the target subscription, resource group, and `export_scope`.
- **EA/MCA vs Pay-As-You-Go dataset versions:** `actual_cost_dataset_version` defaults to `"2021-10-01"` for Enterprise Agreement (EA) and Microsoft Customer Agreement (MCA) scopes. For Pay-As-You-Go (PAYG) subscriptions, set `actual_cost_dataset_version = "2019-11-01"`.
- **Storage naming and replacement:** Pass an explicit, static `storage_account_name` rather than reading dynamically from `POST /onboarding/v2/billing/azure/requirements` on every apply. That endpoint returns the next unused name and would force Terraform to replace the storage account.
- **Storage security and existing resources:** DoiT verifies and ingests exports via Lighthouse-delegated ARM `ListKeys` and `SharedKeyCredential` over `https://<storage_account_name>.blob.core.windows.net/`. Keep Shared Key access (`shared_access_key_enabled = true`) and public HTTPS reachability enabled; disabling shared keys or blocking public network access breaks ingestion. When `create_storage_account = false`, the existing storage account must already carry the `doit-customer-id = <doit_customer_id>` ownership tag and meet those access requirements. When `create_resource_group = false` and `manage_lighthouse_delegation = true`, use a resource group dedicated to billing exports because Lighthouse delegates `Contributor` at the resource group scope.
- **Registration and initial ingestion delay:** This module provisions Azure resources only. After `terraform apply` completes and the initial export writes `manifest.json`, register the subscription in DoiT via the DoiT Console or `POST /onboarding/v2/billing/azure/subscriptions` using the module outputs. After registration, `isBillingIngested` starts `false` and turns `true` asynchronously once the next scheduled daily Azure billing ETL run completes (typically within 24 hours).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.7 |
| azapi | ~> 2.0 |
| azurerm | ~> 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azapi | ~> 2.0 |
| azurerm | ~> 4.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azapi_resource.actual_cost_export](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [azapi_resource.focus_cost_export](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [azapi_resource_action.run_actual_cost_export](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource_action) | resource |
| [azapi_resource_action.run_focus_cost_export](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource_action) | resource |
| [azurerm_lighthouse_assignment.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/lighthouse_assignment) | resource |
| [azurerm_lighthouse_definition.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/lighthouse_definition) | resource |
| [azurerm_resource_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_storage_account.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account) | resource |
| [azurerm_storage_container.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container) | resource |
| [azurerm_storage_management_policy.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_management_policy) | resource |
| [azurerm_client_config.current](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config) | data source |
| [azurerm_resource_group.existing](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/resource_group) | data source |
| [azurerm_storage_account.existing](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/storage_account) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| doit_customer_id | DoiT customer identifier written to the required doit-customer-id storage account ownership tag. | `string` | n/a | yes |
| location | Azure region for the resource group and storage account when created by this module. | `string` | n/a | yes |
| storage_account_name | Globally unique Azure storage account name (3-24 lowercase alphanumeric characters). Set explicitly rather than reading dynamically from requirements so repeated applies do not recreate the storage account. | `string` | n/a | yes |
| actual_cost_dataset_version | Dataset version for the ActualCost export (for example 2021-10-01 for EA/MCA or 2019-11-01 for Pay-As-You-Go). | `string` | `"2021-10-01"` | no |
| actual_cost_export_name | Name of the required daily ActualCost Cost Management export. | `string` | `"DoiT-BillingDataExport"` | no |
| blob_retention_days | Number of days after modification before exported block blobs are deleted by the storage lifecycle policy. Only applies when create_storage_account is true. | `number` | `2` | no |
| container_name | Blob container name receiving Cost Management exports. | `string` | `"exportcontainer"` | no |
| create_resource_group | Whether to create the resource group holding the billing export storage account. Set to false to use an existing resource group. | `bool` | `true` | no |
| create_storage_account | Whether to create the billing export storage account and its blob lifecycle policy. Set to false to use an existing storage account that already carries the doit-customer-id tag. | `bool` | `true` | no |
| directory_prefix | Root folder prefix inside the blob container scanned by DoiT for Cost Management export manifests (no leading or trailing slash). | `string` | `"exportfiles"` | no |
| enable_focus_cost_export | Whether to also create a daily FocusCost export in the same container and prefix so DoiT can enable amortized cost ingestion. | `bool` | `false` | no |
| export_recurrence_end_date | RFC 3339 UTC end timestamp for the daily Cost Management export schedule. | `string` | `"2050-12-31T00:00:00Z"` | no |
| export_recurrence_start_date | RFC 3339 UTC start timestamp for the daily Cost Management export schedule. | `string` | `"2025-01-01T00:00:00Z"` | no |
| export_scope | Azure resource scope for the Cost Management exports (for example a subscription, management group, or billing account scope). Defaults to /subscriptions/<subscription_id>. | `string` | `null` | no |
| focus_cost_dataset_version | Dataset version for the optional FocusCost export. | `string` | `"1.0"` | no |
| focus_cost_export_name | Name of the optional daily FocusCost Cost Management export. | `string` | `"DoiT-FocusCostExport"` | no |
| lighthouse_managing_tenant_id | DoiT Microsoft Entra managing tenant UUID for Azure Lighthouse delegation. | `string` | `"5c0d2242-8740-49a1-9284-8dbb6365df6e"` | no |
| lighthouse_offer_name | Azure Lighthouse registration definition offer name. | `string` | `"Doit billing data export"` | no |
| lighthouse_principal_id | DoiT Microsoft Entra principal UUID granted access via Azure Lighthouse. | `string` | `"d9dad54d-c5fe-444e-84e7-0a29db9c857d"` | no |
| manage_lighthouse_delegation | Whether to create the Azure Lighthouse registration definition and resource-group assignment granting DoiT access to the billing export storage account. | `bool` | `true` | no |
| resource_group_name | Azure resource group name holding the billing export storage account. | `string` | `"doit-billing-data-export"` | no |
| storage_account_replication_type | Replication type for the created Azure storage account. | `string` | `"LRS"` | no |
| subscription_id | Azure subscription UUID holding the export resource group and storage account. Defaults to the subscription configured on the azurerm provider. | `string` | `null` | no |
| tags | Tags applied to created Azure resources. The required doit-customer-id tag is always merged onto the storage account. | `map(string)` | `{}` | no |
| trigger_initial_run | Whether to trigger an immediate Cost Management export execution after creation so manifest.json is written before DoiT billing registration. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| actual_cost_export_id | Azure resource ID of the ActualCost Cost Management export. |
| actual_cost_export_name | Name of the ActualCost Cost Management export. |
| container_name | Blob container name receiving Cost Management exports. |
| directory_prefix | Root folder prefix inside the blob container scanned by DoiT. |
| focus_cost_export_id | Azure resource ID of the optional FocusCost Cost Management export, or null when disabled. |
| focus_cost_export_name | Name of the optional FocusCost Cost Management export, or null when disabled. |
| lighthouse_assignment_id | Azure resource ID of the Lighthouse registration assignment on the export resource group, or null when manage_lighthouse_delegation is false. |
| lighthouse_definition_id | Azure resource ID of the Lighthouse registration definition, or null when manage_lighthouse_delegation is false. |
| resource_group_id | Azure resource ID of the resource group holding the billing export storage account. |
| resource_group_name | Azure resource group name holding the billing export storage account. |
| storage_account_id | Azure resource ID of the storage account receiving Cost Management exports. |
| storage_account_name | Azure storage account name receiving Cost Management exports. |
| subscription_id | Normalized lowercase Azure subscription UUID holding the export storage account. |
<!-- END_TF_DOCS -->
