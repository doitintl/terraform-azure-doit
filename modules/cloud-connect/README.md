# Azure Cloud Connect (`modules/cloud-connect`)

Provisions Microsoft Entra and Azure management-group RBAC resources required by DoiT Cloud Intelligence Azure Cloud Connect (`/onboarding/v2/cloud-connect/azure/...`):

- Optionally provisions DoiT's multi-tenant Enterprise Application service principal in the tenant (or reuses an existing one)
- Assigns deduplicated built-in Azure roles at the target management group with deterministic UUIDv5 assignment names and `description = var.customer_binding`:
  - `advisor`, `fsk8s-core`, `composer`, `cloud-diagrams` → `Reader` (`acdd72a7-3385-48ef-bd42-f606fba81ae7`)
  - `advisor-cost` → `Cost Management Reader` (`72fafb9e-0641-4937-9268-a91bfd8191a3`)
  - `attribute` → `Monitoring Reader` (`43d0d8ad-25c7-4714-9337-8ba259a9fe05`)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.7 |
| azuread | ~> 3.0 |
| azurerm | ~> 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azuread | ~> 3.0 |
| azurerm | ~> 4.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azuread_service_principal.doit](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/service_principal) | resource |
| [azurerm_role_assignment.management_group](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azuread_service_principal.existing](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/service_principal) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| customer_binding | Customer-specific binding marker returned by POST /onboarding/v2/cloud-connect/azure/requirements (identity.customerBinding), written to each role assignment description. | `string` | n/a | yes |
| doit_application_id | DoiT multi-tenant Microsoft Entra application (client) UUID returned by POST /onboarding/v2/cloud-connect/azure/requirements. | `string` | n/a | yes |
| management_group_id | Azure management group ID (not display name) where DoiT Cloud Connect role assignments are created. | `string` | n/a | yes |
| create_service_principal | Whether to provision DoiT's Enterprise Application service principal in the Microsoft Entra tenant. Set to false if it already exists or directory writes are managed outside Terraform. | `bool` | `true` | no |
| features | Set of DoiT Azure Cloud Connect management-group feature IDs to grant roles for. | `set(string)` | ```[ "advisor" ]``` | no |
| service_principal_object_id | Optional object ID of an existing DoiT service principal in the tenant when create_service_principal is false. When null, the module looks it up by doit_application_id. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| assigned_role_definition_ids | Sorted list of deduplicated Azure built-in role definition UUIDs assigned at the management group. |
| doit_application_id | DoiT multi-tenant Microsoft Entra application (client) UUID. |
| enabled_features | Sorted list of Azure Cloud Connect feature IDs granted by this module. |
| management_group_id | Azure management group ID where Cloud Connect roles were assigned. |
| management_group_scope | Full Azure management group scope path. |
| role_assignment_ids | Map of Azure role definition UUID to created azurerm_role_assignment resource ID. |
| service_principal_object_id | Object ID of the DoiT service principal in the Microsoft Entra tenant. |
<!-- END_TF_DOCS -->
