# terraform-azure-doit

[![Terraform Registry](https://img.shields.io/badge/terraform-registry-623CE4?logo=terraform)](https://registry.terraform.io/modules/doitintl/doit/azure/latest)
[![Tests](https://github.com/doitintl/terraform-azure-doit/actions/workflows/tests.yml/badge.svg)](https://github.com/doitintl/terraform-azure-doit/actions/workflows/tests.yml)

Terraform modules for connecting Microsoft Azure environments to DoiT Cloud Intelligence (DCI) end-to-end:

- **`modules/billing-export`** — resolves billing export requirements from `data.doit_billing_v2_azure_requirements`, provisions the Azure resource group, tagged storage account with blob lifecycle retention, private container, Azure Lighthouse delegation, and daily `ActualCost` (plus optional `FocusCost`) Cost Management exports, and registers the subscription in DoiT with `doit_billing_v2_azure_subscription`.
- **`modules/cloud-connect`** — resolves Cloud Connect requirements from `data.doit_cloudconnect_v2_azure_requirements`, provisions DoiT's multi-tenant Enterprise Application service principal (optional) and deduplicated management-group RBAC role assignments carrying the customer binding marker, and registers the management group in DoiT with `doit_cloudconnect_v2_azure_management_group`.

## Usage

### Billing export

See [`modules/billing-export/README.md`](modules/billing-export/README.md) for Azure resource provider registrations, operator permissions, EA/MCA vs Pay-As-You-Go dataset versions, existing-resource requirements, and ingestion timing.

```hcl
module "azure_billing_export" {
  source  = "doitintl/doit/azure//modules/billing-export"
  version = "~> 0.2"

  location                 = "eastus"
  enable_focus_cost_export = true
}
```

### Cloud Connect management group

See [`modules/cloud-connect/README.md`](modules/cloud-connect/README.md) for required management-group RBAC and Microsoft Entra permissions, policy snapshot pinning, service principal reuse modes, and destroy safety.

```hcl
module "azure_cloud_connect" {
  source  = "doitintl/doit/azure//modules/cloud-connect"
  version = "~> 0.2"

  management_group_id = "mg-finops"
  features            = ["advisor", "advisor-cost", "attribute"]
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.7 |
| azapi | ~> 2.0 |
| azuread | ~> 3.0 |
| azurerm | ~> 4.0 |
| doit | >= 1.14.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| billing_export | ./modules/billing-export | n/a |
| cloud_connect | ./modules/cloud-connect | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| billing_export | Configuration for the Azure billing data export submodule. Set to null to skip billing export provisioning. | ```object({ location = string doit_customer_id = optional(string) storage_account_name = optional(string) subscription_id = optional(string) create_resource_group = optional(bool, true) resource_group_name = optional(string) create_storage_account = optional(bool, true) storage_account_replication_type = optional(string, "LRS") container_name = optional(string) directory_prefix = optional(string) blob_retention_days = optional(number) manage_lighthouse_delegation = optional(bool, true) lighthouse_managing_tenant_id = optional(string) lighthouse_offer_name = optional(string) lighthouse_principal_id = optional(string) export_scope = optional(string) actual_cost_export_name = optional(string, "DoiT-BillingDataExport") actual_cost_dataset_version = optional(string, "2021-10-01") enable_focus_cost_export = optional(bool, false) focus_cost_export_name = optional(string, "DoiT-FocusCostExport") focus_cost_dataset_version = optional(string, "1.0") export_recurrence_start_date = optional(string, "2025-01-01T00:00:00Z") export_recurrence_end_date = optional(string, "2050-12-31T00:00:00Z") trigger_initial_run = optional(bool, true) register_with_doit = optional(bool, true) tags = optional(map(string), {}) })``` | `null` | no |
| cloud_connect | Configuration for the Azure Cloud Connect management-group submodule. Set to null to skip Cloud Connect RBAC provisioning. | ```object({ management_group_id = string tenant_id = optional(string) doit_application_id = optional(string) customer_binding = optional(string) features = optional(set(string), ["advisor"]) policy_version = optional(string, "2026-12-01") create_service_principal = optional(bool, true) service_principal_object_id = optional(string) register_with_doit = optional(bool, true) })``` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| billing_export | Outputs from the Azure billing export submodule, or null when billing_export is not configured. |
| cloud_connect | Outputs from the Azure Cloud Connect submodule, or null when cloud_connect is not configured. |
<!-- END_TF_DOCS -->

## Provider configuration

Configure the required Azure and DoiT providers in your root Terraform configuration:

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
    doit = {
      source  = "doitintl/doit"
      version = ">= 1.14.0"
    }
  }
}

provider "azurerm" {
  features {}
}

provider "azapi" {}

provider "azuread" {}

provider "doit" {}
```

When using a single submodule directly, only its required providers are needed (`azurerm` + `azapi` + `doit` for `modules/billing-export`; `azurerm` + `azuread` + `doit` for `modules/cloud-connect`).

## Examples

- [billing-export](examples/billing-export): standalone Azure billing data export (`ActualCost` + `FocusCost`) and DoiT registration
- [cloud-connect](examples/cloud-connect): standalone Azure Cloud Connect management-group RBAC and DoiT registration
- [complete](examples/complete): root module provisioning and registering both billing export and Cloud Connect

## Development

Changes to this module reach customers through the Terraform Registry. Treat inputs, outputs, and resource addresses as public API: breaking changes require a `!` in the commit type, and renamed resources require a `moved` block.

### Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.7 or later, for `terraform test`
- [TFLint](https://github.com/terraform-linters/tflint)
- [terraform-docs](https://terraform-docs.io/user-guide/installation/)
- [pre-commit](https://pre-commit.com/#install)

### Tests

Run every check that CI runs:

```shell
scripts/tests/run-all.sh
```

It checks formatting, validates the root module, submodules, and examples, runs `terraform test` (using mock providers, so no Azure or DoiT credentials are needed), runs TFLint, and verifies generated README tables.

The sections between `BEGIN_TF_DOCS` and `END_TF_DOCS` in each `README.md` are generated. After changing variables or outputs, run `terraform-docs -c .terraform-docs.yml <dir>` instead of editing those blocks by hand.

### pre-commit

The hooks in [.pre-commit-config.yaml](.pre-commit-config.yaml) run the fast checks on every commit: whitespace and YAML checks, `terraform fmt`, `terraform validate`, and commit message format. Install them once per clone:

```shell
pre-commit install --install-hooks
```

This installs both the `pre-commit` and `commit-msg` hooks. The commit message hook runs [scripts/dev/check-commits.sh](scripts/dev/check-commits.sh), the same script CI uses on pull requests.

### Commit messages

Commits follow [Conventional Commits](https://www.conventionalcommits.org/): `type(optional-scope): description`, with types `feat`, `fix`, `chore`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, and `revert`.

## Security

See [SECURITY.md](SECURITY.md) for how to report security vulnerabilities.

## License

MIT
