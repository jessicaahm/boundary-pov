# Boundary POV with Terraform

References:
- Pre-requisite (Set up infra)
    - [Azure Compute] https://learn.microsoft.com/en-us/azure/virtual-machines/linux/quick-create-terraform?tabs=azure-cli
- USE CASE 1 [Self-Managed Workers - HCP]: https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-workers
- USE CASE 2 [INTGERATE WITH AZURE ENTRA_ID]: 
    - https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-azure
    - Connect to SSH - https://developer.hashicorp.com/boundary/tutorials/get-started-community/community-get-started-connect
- USE CASE 3 [OIDC-IDP-GROUP]: https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-idp-groups
- USE CASE 6 [Session Management]: https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-sessions
- USE CASE 8: Host Discovery (Azure): 
    - https://developer.hashicorp.com/boundary/docs/concepts/host-discovery/azure
    - Troubleshoot - https://developer.hashicorp.com/boundary/tutorials/host-management/azure-host-catalogs

**Test cases**:
- HCPB-001 Deploy HCP Boundary Cluster with self-managed workers
- HCPB-002 OIDC Authentication with Microsoft Entra ID - Done
- HCPB-003 Authorization via Managed Group defined in Microsoft Entra ID - Done (Need to test)
- HCPB-004 Secure network access with multi-hop sessions
- HCPB-005 MSSQL database access2 with dynamic credentials from Vault
- HCPB-006 Session Management - Done
- HCPB-007 SSH session recording stored with playback
- HCPB-008 Automated discovery of target hosts and services - Done
- HCPB-009 User activities recorded in audit logs

> NOTES
> This sample uses [scope](https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-scopes) `global`. Please create a different scope for your environment.

### Pre-requisite setup

```sh
Load all .env variables to global environment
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

```sh {"terminalRows":"9"}
# Login to Azure using tenant ID from .env
echo $TENANT_ID
az login --tenant $TENANT_ID
```

```sh
az account set --subscription $subscriptionid
```

```sh
terraform init
```

```sh {"terminalRows":"20"}
terraform apply -auto-approve #apply terraform changes 
```

```sh
# save private key
terraform output -raw ssh_private_key > boundary_vm_key

```

```sh
# Access Target IP
ssh -i boundary_vm_key ubuntu@$LINUX_IP
# Set correct permissions for private key
chmod 600 boundary_vm_key 
```

```sh
# Assign Reader role to the application [This should be added to Terraform]
az role assignment create \
  --assignee d7c0707c-549e-4b57-9ebc-db142ff0104f \
  --role "Reader" \
  --scope "/subscriptions/a112b13f-dd41-457c-bed2-a9bc53386414"
```

> ATTENTION: If reader role is not granted host catalog will not be able to discover host!

```sh
# Optional: some useful commands
# Determine SKU availability in region
az vm list-skus --location westus2 --size Standard_D --all --output table
```

### HCPB-001 Deploy HCP Boundary Cluster with self-managed workers

```sh

```

### HCPB-002 OIDC Authentication with Microsoft Entra ID

```sh
# Get current user Object ID from Azure AD
OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)
echo "Current User Object ID: $OBJECT_ID"

# # Export as environment variable for use in Terraform
# export OBJECT_ID=$OBJECT_ID 
# export BOUNDARY_ADDR= # Update boundary address here
# export SCOPE_ID= # Update scope ID here
```

```sh
# # Create main.tf file
# cat <<EOF > main.tf
# terraform {
#   required_providers {
#     boundary = {
#       source  = "hashicorp/boundary"
#       version = "1.0.12"
#     }
#     azurerm = {
#       source  = "hashicorp/azurerm"
#       version = "~> 3.0.2"
#     }
#     azuread = {
#       source  = "hashicorp/azuread"
#       version = "~> 2.0"
#     }
#     random = {
#       source  = "hashicorp/random"
#       version = "~> 3.0"
#     }
#   }
# }

# provider "boundary" {
#   addr                            = "$BOUNDARY_ADDR" # updateme
#   auth_method_id                  = "$AUTH_METHOD_ID"    # updateme
#   password_auth_method_login_name = "$BOUNDARY_USER"             # updateme
#   password_auth_method_password   = "$BOUNDARY_PWD"           # updateme
# }

# # Create a new Auth methods OIDC in boundary
# resource "boundary_auth_method_oidc" "provider" {
#   name                 = "Azure"
#   description          = "OIDC auth method for Azure"
#   scope_id             = "$SCOPE_ID"                  # updateme
#   issuer               = "https://login.microsoftonline.com/${data.azuread_client_config.current.tenant_id}/v2.0"   # updateme
#   client_id            = azuread_application.boundary_app.client_id   # Application Client ID
#   client_secret        = azuread_application_password.boundary_app_secret.value     # Client Secret Value
#   signing_algorithms   = ["RS256"]
#   api_url_prefix       = "$BOUNDARY_ADDR"             # updateme
#   is_primary_for_scope = true
#   state                = "active-public"
# }

# resource "boundary_account_oidc" "oidc_user" {
#   name           = "user1"
#   description    = "OIDC account for user created"
#   auth_method_id = boundary_auth_method_oidc.provider.id
#   issuer  = "https://login.microsoftonline.com/${data.azuread_client_config.current.tenant_id}/v2.0"  # updateme
#   subject = "$OBJECT_ID"
# }
# EOF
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

```sh
# Authentication
boundary authenticate oidc -auth-method-id $(terraform output -raw boundary_auth_method_id)

```

### HCPB-003 Authorization via Managed Group defined in Microsoft Entra ID

```sh {"terminalRows":"2"}
boundary auth-methods list -recursive #Not required: But can use this to verify the list of auth methods created in the earlier session
```

```sh
# Login to Boundary with an admin user
boundary authenticate password -auth-method-id $AUTH_METHOD_ID -login-name $BOUNDARY_USER 
```

```sh {"terminalRows":"22"}
# List accounts associated to the OIDC auth methods created via terraform
export OIDC_AUTH_METHOD_ID=$(terraform output -raw boundary_auth_method_id)
boundary accounts list -auth-method-id $OIDC_AUTH_METHOD_ID -format json | jq -r '.items[].attributes'

```

```sh {"terminalRows":"17"}
boundary accounts read -id $OIDC_ACCT_ID -format json | jq --color-output '.'
```

```sh
# Get Managed Group ID
export MG_OIDC_ID=$(terraform output -raw managed-group-id)
```

```sh
echo $OIDC_AUTH_METHOD_ID
```

```sh
# authenticate with OIDC auth methods to update the account attributes
boundary authenticate oidc -auth-method-id $OIDC_AUTH_METHOD_ID

```

```sh
# Login to Boundary with an admin user
boundary authenticate password -auth-method-id $AUTH_METHOD_ID -login-name $BOUNDARY_USER 
```

```sh {"terminalRows":"25"}
boundary managed-groups read -id $MG_OIDC_ID

#Sample output:
#   Member IDs:
#     acctoidc_baqUgDE3pu
```

```sh
# export role ID
export ROLE_ID=$(terraform output -raw role-id)
echo "Role ID: $ROLE_ID"
```

```sh {"terminalRows":"15"}
boundary roles read -id $ROLE_ID

#Sample output:
#   Canonical Grants:
#     ids=*;type=role;actions=list,read

```

```sh
# Verify permissions
boundary authenticate oidc -auth-method-id $OIDC_AUTH_METHOD_ID
```

```sh {"terminalRows":"18"}
# Get Scope ID
export SCOPE_ID=$(terraform output -raw scope-id)
echo "Connecting to Boundary target in scope: $SCOPE_ID"
# Get Target ID
export TARGET_ID=$(boundary targets list -scope-id $SCOPE_ID -recursive -format json | jq -r '.items[].id')
echo "Connecting to Boundary target: $TARGET_ID"

```

```sh
# Connect to Boundary target with OIDC authentication. It will fail as authorize-session need to be granted
boundary connect ssh -target-id $TARGET_ID

```

```sh
# Login to Boundary with an admin user
boundary authenticate password -auth-method-id $AUTH_METHOD_ID -login-name $BOUNDARY_USER 
```

```sh
# Connect to Boundary target with password authentication (with local password)
boundary connect ssh -target-id $TARGET_ID boundary connect ssh -- -l ubuntu -i boundary_vm_key

```

### HCPB-006 Session Management

```sh
# List Project ID
export PROJECT_ID=$(boundary scopes list -scope-id $SCOPE_ID -format json | jq -r '.items[] | select(.type == "project") | .id')
echo "Project ID: $PROJECT_ID"
```

```sh
boundary sessions list -scope-id=$PROJECT_ID
```

```sh
# Run the following command if there are no sessions created
# Connect to Boundary target with password authentication (with local password)
boundary connect ssh -target-id $TARGET_ID boundary connect ssh -- -l ubuntu -i boundary_vm_key
```

```sh
# List sessions again, now you should see the session created
boundary sessions list -scope-id=$PROJECT_ID
```
