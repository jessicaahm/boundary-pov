terraform {
  required_providers {
    boundary = {
      source  = "hashicorp/boundary"
      version = "1.0.12"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0.2"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

provider "boundary" {
  addr                            = "https://6a8ed9f8-d825-4274-a47e-afea7a6b1b0e.boundary.hashicorp.cloud" # updateme
  auth_method_id                  = "ampw_Jzaio4Q7nu"    # Use password auth method ID, not OIDC
  password_auth_method_login_name = "boundary"             # updateme
  password_auth_method_password   = "P@ssw0rd123"           # updateme
}

# Create a new Auth methods OIDC in boundary
resource "boundary_auth_method_oidc" "provider" {
  name                 = "Azure"
  description          = "OIDC auth method for Azure"
  scope_id             = "global"                  # updateme
  issuer               = "https://login.microsoftonline.com/237fbc04-c52a-458b-af97-eaf7157c0cd4/v2.0"   # updateme
  client_id            = "36e9976d-9590-4282-9ba8-8ceccce7a024"   # updateme
  client_secret        = "IqH8Q~E_vVCwOb2Kblp3JviKcysurLKgareagaw3"     # updateme
  signing_algorithms   = ["RS256"]
  api_url_prefix       = "https://6a8ed9f8-d825-4274-a47e-afea7a6b1b0e.boundary.hashicorp.cloud"             # updateme
  is_primary_for_scope = true
  state                = "active-public"
}

resource "boundary_account_oidc" "oidc_user" {
  name           = "user1"
  description    = "OIDC account for user created"
  auth_method_id = boundary_auth_method_oidc.provider.id
  issuer  = "https://login.microsoftonline.com/237fbc04-c52a-458b-af97-eaf7157c0cd4/v2.0"  # updateme
  subject = "0d19635b-4df1-4725-aa59-574ec98b6330"
}

output "boundary_auth_method_id" {
  value = boundary_auth_method_oidc.provider.id
  description = "The ID of the OIDC auth method created in Boundary"
}

output "boundary_oidc_account_id" {
  value = boundary_account_oidc.oidc_user.id
  description = "The ID of the OIDC account created in Boundary"
}