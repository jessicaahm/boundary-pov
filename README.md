# Boundary POV with Terraform

References:
- USE CASE 1 [INTGERATE WITH AZURE ENTRA_ID]: https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-azure

**Test cases**:
- HCPB-001 Deploy HCP Boundary Cluster with self-managed workers
- HCPB-002 OIDC Authentication with Microsoft Entra ID
- HCPB-003 Authorization via Managed Group defined in Microsoft Entra ID
- HCPB-004 Secure network access with multi-hop sessions
- HCPB-005 MSSQL database access2 with dynamic credentials from Vault
- HCPB-006 Session Management
- HCPB-007 SSH session recording stored with playback
- HCPB-008 Automated discovery of target hosts and services
- HCPB-009 User activities recorded in audit logs

```sh
# Load all .env variables to global environment
load_env() {
    [ -f .env ] && set -a && source .env && set +a || echo "Error: .env file not found!"
}

# Get specific variable from .env and export to global
get_env_var() {
    [ -z "$1" ] && echo "Usage: get_env_var <variable_name>" && return 1
    if [ -f .env ]; then
        local value=$(grep "^$1=" .env | cut -d '=' -f2-)
        [ -n "$value" ] && export $1="$value" && echo "$value" || echo "Variable '$1' not found"
    else
        echo "Error: .env file not found!"
    fi
}

# List all .env variables
list_env_vars() {
    [ -f .env ] && grep -v '^#' .env | grep -v '^$' || echo "Error: .env file not found!"
}

# Initialize all variables globally
load_env
```

```sh
# Login to Azure using tenant ID from .env
az login --tenant $TENANT_ID
```

```sh
az account set --subscription $subscriptionid
```

```sh
# Get current user Object ID from Azure AD
OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)
echo "Current User Object ID: $OBJECT_ID"

# Export as environment variable for use in Terraform
export OBJECT_ID=$OBJECT_ID

```

```sh
# Create main.tf file
cat <<EOF > main.tf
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
  addr                            = "$BOUNDARY_ADDR" # updateme
  auth_method_id                  = "$AUTH_METHOD_ID"    # updateme
  password_auth_method_login_name = "$BOUNDARY_USER"             # updateme
  password_auth_method_password   = "$BOUNDARY_PWD"           # updateme
}

# Create a new Auth methods OIDC in boundary
resource "boundary_auth_method_oidc" "provider" {
  name                 = "Azure"
  description          = "OIDC auth method for Azure"
  scope_id             = "$SCOPE_ID"                  # updateme
  issuer               = "$ISSUER"   # updateme
  client_id            = "$CLIENT_ID"   # updateme
  client_secret        = "$CLIENT_SECRET"     # updateme
  signing_algorithms   = ["RS256"]
  api_url_prefix       = "$BOUNDARY_ADDR"             # updateme
  is_primary_for_scope = true
  state                = "active-public"
}

resource "boundary_account_oidc" "oidc_user" {
  name           = "user1"
  description    = "OIDC account for user created"
  auth_method_id = boundary_auth_method_oidc.provider.id
  issuer  = "$ISSUER"  # updateme
  subject = "$OBJECT_ID"
}
EOF
```

```sh
terraform init
```

```sh
terraform apply -auto-approve
```

```sh
# Update Auth Method OIDC created earlier to an active state
boundary authenticate password -auth-method-id $AUTH_METHOD_ID -login-name $BOUNDARY_USER 
```

```sh
# Show Output
OIDC_AUTH_METHOD_ID=$(terraform output -raw boundary_auth_method_id)
echo "Auth Method ID: $OIDC_AUTH_METHOD_ID"

# Ensure state is updated as active-public and Is Primary for scope: true
boundary auth-methods read -id $OIDC_AUTH_METHOD_ID
```
