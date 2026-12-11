terraform {
  required_version = ">= 1.7"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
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

provider "azuread" {}

provider "doit" {}
