mock_provider "azurerm" {}
mock_provider "azuread" {}

variables {
  management_group_id = "mg-finops"
  doit_application_id = "00000000-0000-4000-8000-000000000001"
  customer_binding    = "doit-cloud-connect:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}

run "rejects_core_feature_on_azure" {
  command = plan

  variables {
    features = ["core"]
  }

  expect_failures = [var.features]
}

run "rejects_empty_features" {
  command = plan

  variables {
    features = []
  }

  expect_failures = [var.features]
}

run "rejects_invalid_customer_binding" {
  command = plan

  variables {
    customer_binding = "not-a-valid-binding"
  }

  expect_failures = [var.customer_binding]
}

run "rejects_invalid_application_id" {
  command = plan

  variables {
    doit_application_id = "not-a-uuid"
  }

  expect_failures = [var.doit_application_id]
}
