terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.11"
    }
    boundary = {
      source  = "hashicorp/boundary"
      version = "~> 1.3.1"
    }
    hcp = {
      source  = "hashicorp/hcp"
      version = "~> 0.109.0"
    }
    vault = {
      source  = "hashicorp/vault"
      version = "~> 5.2.1"
    }
  }
}

provider "azurerm" {
  # Configuration options
  features {}
  
  # Explicitly specify subscription ID from Azure CLI
  subscription_id = var.subscription_id
}

provider "boundary" {
  # The Boundary provider configuration
  # These settings are optional during initial deployment since the Boundary
  # controller needs to be deployed first. You can configure these later
  # when you need to manage Boundary resources via Terraform
  addr                   = var.boundary_url != "" ? var.boundary_url : null
  auth_method_id         = var.boundary_auth_method_id != "" ? var.boundary_auth_method_id : null
  auth_method_login_name = var.boundary_username != "" ? var.boundary_username : null
  auth_method_password   = var.boundary_password != "" ? var.boundary_password : null
}


