# Azure Cloud Connect (`modules/cloud-connect`)

Resolves requirements from `data.doit_cloudconnect_v2_azure_requirements`, provisions Microsoft Entra and Azure management-group RBAC resources, and registers the management group in DoiT with `doit_cloudconnect_v2_azure_management_group`:

- Resolves DoiT's multi-tenant Microsoft Entra application ID, customer binding marker, and deduplicated built-in Azure roles for `features` against a pinned `policy_version` snapshot (default `"2026-12-01"`)
- Optionally provisions DoiT's multi-tenant Enterprise Application service principal in the tenant (or reuses an existing one)
- Assigns each required built-in Azure role at the target management group with deterministic UUIDv5 assignment names and `description = customer_binding`
- Registers the management group and enabled features in DoiT (`doit_cloudconnect_v2_azure_management_group`) when `register_with_doit = true` (default)

## Prerequisites and lifecycle safety

- **Operator Azure RBAC permissions:** The applying identity needs `Owner` or `User Access Administrator` (`Microsoft.Authorization/roleAssignments/write`) at the target management group (`/providers/Microsoft.Management/managementGroups/<management_group_id>`). Subscription `Owner` alone does not grant management-group access.
- **Operator Microsoft Entra permissions:**
  - `create_service_principal = true` (default): requires Entra permissions to create an Enterprise Application service principal (such as `Application Administrator`, `Cloud Application Administrator`, or `Application.ReadWrite.All`).
  - `create_service_principal = false` with `service_principal_object_id = null`: requires read access to look up the existing service principal by `doit_application_id`.
  - `create_service_principal = false` with `service_principal_object_id` set: makes no Microsoft Entra directory calls.
- **Policy snapshot pinning:** `policy_version` defaults to `"2026-12-01"` so repeated `terraform plan`/`apply` runs stay deterministic across catalog snapshot updates. Bump `policy_version` intentionally to adopt new role requirements, or set it to `null` to track the latest published snapshot.
- **Blast radius and destroy safety:** Assigned roles are read-only and inherited by all child management groups and subscriptions under `management_group_id`. When `create_service_principal = true`, `terraform destroy` deletes the tenant-wide DoiT Enterprise Application service principal; set `create_service_principal = false` if the service principal already exists or is shared outside this Terraform state. Destroying this module removes role assignments and the DoiT Cloud Connect registration managed in its state.
- **RBAC propagation timing:** Azure can take a few minutes to make new management-group role assignments visible to DoiT. If `doit_cloudconnect_v2_azure_management_group` fails on the first apply with a customer binding or missing role error, re-run `terraform apply`.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.7 |
| azuread | ~> 3.0 |
| azurerm | ~> 4.0 |
| doit | >= 1.14.0 |

## Providers

| Name | Version |
| ---- | ------- |
| azuread | ~> 3.0 |
| azurerm | ~> 4.0 |
| doit | >= 1.14.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azuread_service_principal.doit](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/service_principal) | resource |
| [azurerm_role_assignment.management_group](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [doit_cloudconnect_v2_azure_management_group.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/resources/cloudconnect_v2_azure_management_group) | resource |
| [azuread_service_principal.existing](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/service_principal) | data source |
| [azurerm_client_config.current](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config) | data source |
| [doit_cloudconnect_v2_azure_requirements.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/data-sources/cloudconnect_v2_azure_requirements) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| management_group_id | Azure management group ID (not display name) where DoiT Cloud Connect role assignments are created. | `string` | n/a | yes |
| create_service_principal | Whether to provision DoiT's Enterprise Application service principal in the Microsoft Entra tenant. Set to false if it already exists or directory writes are managed outside Terraform. | `bool` | `true` | no |
| customer_binding | Optional override for the customer-specific binding marker written to each role assignment description. Defaults to identity.customer_binding returned by data.doit_cloudconnect_v2_azure_requirements. | `string` | `null` | no |
| doit_application_id | Optional override for DoiT's multi-tenant Microsoft Entra application (client) UUID. Defaults to identity.application_id returned by data.doit_cloudconnect_v2_azure_requirements. | `string` | `null` | no |
| features | Set of DoiT Azure Cloud Connect management-group feature IDs to enable and grant roles for. | `set(string)` | ```[ "advisor" ]``` | no |
| policy_version | Immutable DoiT Cloud Connect policy snapshot version (YYYY-MM-DD) used to keep resolved Azure built-in roles stable across runs. Set to null to track the latest published snapshot. | `string` | `"2026-12-01"` | no |
| register_with_doit | Whether to register the Azure management group in DoiT using doit_cloudconnect_v2_azure_management_group after assigning the required roles. | `bool` | `true` | no |
| service_principal_object_id | Optional object ID of an existing DoiT service principal in the tenant when create_service_principal is false. When null, the module looks it up by doit_application_id. | `string` | `null` | no |
| tenant_id | Microsoft Entra tenant UUID holding the management group. Defaults to the tenant configured on the azurerm provider. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| assigned_role_definition_ids | Sorted list of deduplicated Azure built-in role definition UUIDs assigned at the management group. |
| customer_binding | Customer-specific binding marker written to each management-group role assignment description. |
| doit_application_id | DoiT multi-tenant Microsoft Entra application (client) UUID. |
| doit_binding_id | Binding key of the registered DoiT Cloud Connect Azure management group connection, or null when register_with_doit is false. |
| doit_connection_id | ID of the registered DoiT Cloud Connect Azure management group connection, or null when register_with_doit is false. |
| doit_registration_status | Registration status of the DoiT Cloud Connect Azure management group connection, or null when register_with_doit is false. |
| enabled_features | Sorted list of Azure Cloud Connect feature IDs granted by this module. |
| management_group_id | Azure management group ID where Cloud Connect roles were assigned. |
| management_group_scope | Full Azure management group scope path. |
| policy_version | Resolved DoiT Cloud Connect policy snapshot version used to determine required Azure roles. |
| role_assignment_ids | Map of Azure role definition UUID to created azurerm_role_assignment resource ID. |
| service_principal_object_id | Object ID of the DoiT service principal in the Microsoft Entra tenant. |
| tenant_id | Normalized lowercase Microsoft Entra tenant UUID holding the management group. |
<!-- END_TF_DOCS -->
