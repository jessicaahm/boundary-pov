# HCP Boundary POV with Terraform

References:


- Pre-requisite (Set up infra)
   - [Azure Compute] https://learn.microsoft.com/en-us/azure/virtual-machines/linux/quick-create-terraform?tabs=azure-cli

- USE CASE 1 [Self-Managed Workers - HCP]: 
   - https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-workers
   - Worker Types - https://developer.hashicorp.com/hcp/docs/boundary/self-managed-workers
   - Self-Managed Workers Operations: https://developer.hashicorp.com/hcp/docs/boundary/self-managed-workers
- USE CASE 2 [INTGERATE WITH AZURE ENTRA_ID]:
   - https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-azure
   - Connect to SSH - https://developer.hashicorp.com/boundary/tutorials/get-started-community/community-get-started-connect

- USE CASE 3 [OIDC-IDP-GROUP]: https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-idp-groups
- USE CASE 4 [Multi-Hop]: https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-multi-hop - done
- USE CASE 5 [Integration with Vault]: https://developer.hashicorp.com/boundary/tutorials/credential-management/hcp-vault-cred-brokering-quickstart#credential-stores
- USE CASE 6 [Session Management]: https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-sessions
- USE CASE 8: Host Discovery (Azure):
   - https://developer.hashicorp.com/boundary/docs/concepts/host-discovery/azure
   - Troubleshoot - https://developer.hashicorp.com/boundary/tutorials/host-management/azure-host-catalogs
- General:
   - Boundary Reference Architecture: https://github.com/hashicorp/boundary-reference-architecture
   - Credential Injection vs Brokering: https://developer.hashicorp.com/boundary/docs/concepts/credential-management
   - Credential Brokering to MSSQL in Azure using SSMS: https://support.hashicorp.com/hc/en-us/articles/24225481094931-HCP-Boundary-Vault-Credential-Brokering-for-MSSQL-Server-Connection-in-Azure-via-SSMS-Azure-Data-Studio
   - Setup MSSQL Server (On-Prem): https://hub.docker.com/r/microsoft/mssql-server
   - Install Docker Desktop: https://hub.docker.com/r/microsoft/mssql-server
   - NSG and how it work: https://learn.microsoft.com/en-us/azure/virtual-network/network-security-group-how-it-works

**Test cases**:

- HCPB-001 Deploy HCP Boundary Cluster with self-managed workers - Done
- HCPB-002 OIDC Authentication with Microsoft Entra ID - Done
- HCPB-003 Authorization via Managed Group defined in Microsoft Entra ID - Done *Limitation in Doormat to test multiple groups/roles
- HCPB-004 Secure network access with multi-hop sessions
- HCPB-005 MSSQL database access2 with dynamic credentials from Vault - done
- HCPB-006 Session Management - Done
- HCPB-007 SSH session recording stored with playback
- HCPB-008 Automated discovery of target hosts and services - Done
- HCPB-009 User activities recorded in audit logs

> NOTES
> This sample uses [scope](https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-scopes) `global`. Please create a different scope for your environment.

### Pre-requisite setup

```sh
#Load all .env variables to global environment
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
# Connect to the boundary worker node
ssh -i boundary_vm_key ubuntu@$(terraform output -raw worker_public_ip)
```

```sh
echo "HCP Boundary Address: $BOUNDARY_ADDR"
PUB_IP=$(terraform output -raw worker_public_ip)
echo "Worker Public IP: $PUB_IP"

# Copy and paste this into your ingress worker VM
cat > worker.hcl << EOF 
disable_mlock = true

hcp_boundary_cluster_id = "$(sed -e 's/https:\/\///' -e 's/\.boundary\.hashicorp\.cloud//' <<< ${BOUNDARY_ADDR})"

listener "tcp" {
  address = "0.0.0.0:9202"
  purpose = "proxy"
}

worker {
  public_addr = "${PUB_IP}"
  auth_storage_path = "/home/ubuntu/boundary/worker1"
  tags {
    type = ["worker1", "upstream"]
  }
}
EOF
```

```sh
# Start the Boundary worker
boundary server -config="/home/ubuntu/boundary/worker.hcl"

# Scroll up and look for sample output like this:
# ==> Boundary server configuration:

#                                Cgo: disabled
#                         Listener 1: tcp (addr: "127.0.0.1:9202", max_request_duration: "1m30s", purpose: "proxy")
#                          Log Level: info
#                              Mlock: supported: true, enabled: false
#                            Version: Boundary v0.19.3+ent
#                        Version Sha: 9d1757fb5c3eeb8449da324aa62a2dfa158a82ed
#         Worker Auth Current Key Id: ipad-header-staple-angler-occultist-proved-agile-underling
#   Worker Auth Registration Request: GzusqckarbczHoLGQ4UA25uSR9GhUS1qBTVWSEz8jJB3mtPQpaMfTvPm6JzfvLzETjcZJgtNPakq4tAFhiMbGrWrMJe9aPRLHhUtGgp4W94BHTAwYPunzzBx3U1LveUzxKFNJGqBTwYwRip5VKtJoaxDu769bo7MdLbZm9A5wKVW9MxfoTh8KvUZ4krgyBT9tUFRd63NmUb9FstpFMAynZ6BziVvTt1VTe4iPGm3o4aKpXpRpcS8pPExFoBqdhNGMPTNWqodNr6Qk6FFVRmnup5TFuzPz8e6r7vXfTenoY
#           Worker Auth Storage Path: /home/ubuntu/boundary/worker1
#           Worker Public Proxy Addr: 127.0.0.1:9202

# ==> Boundary server started! Log data will stream in below:
```

> Note: You may see this error. Go ahead and ignore it.
> `{"id":"nUjUMJZuY7","source":"https://hashicorp.com/boundary/hostname/worker","specversion":"1.0","type":"error","data":{"error":"worker.(Worker).upstreamDialerFunc: unknown, unknown: error #0: node is not yet authorized","error_fields":{"Code":0,"Msg":"","Op":"worker.(Worker).upstreamDialerFunc","Wrapped":{}},"id":"e_TKvZj8UaLV","version":"v0.1","op":"worker.(Worker).upstreamDialerFunc"},"datacontentype":"application/cloudevents","time":"2025-08-04T12:13:03.921402297Z"}`

```sh
# Register the worker with Boundary
# Login to Boundary with an admin user
boundary authenticate password -auth-method-id $AUTH_METHOD_ID -login-name $BOUNDARY_USER 
```

```sh
WORKER_TOKEN="GzusqckarbczHoLGQ4UA25uSR9GhUS1qBTVWSEz8jJB3mtPQpaMfTvPm6JzfvLzETjcZJgtNPakq4tAFhiMbGrWrMJe9aPRLHhUtGgp4W94BHTAwYPunzzBx3U1LveUzxKFNJGqBTwYwRip5VKtJoaxDu769bo7MdLbZm9A5wKVW9MxfoTh8KvUZ4krgyBT9tUFRd63NmUb9FstpFMAynZ6BziVvTt1VTe4iPGm3o4aKpXpRpcS8pPExFoBqdhNGMPTNWqodNr6Qk6FFVRmnup5TFuzPz8e6r7vXfTenoY"
boundary workers create worker-led -worker-generated-auth-token=$WORKER_TOKEN
```

```sh
boundary workers list
```

Multi-Hop

```sh
ssh -i boundary_vm_key ubuntu@$(terraform output -raw egress_worker_public_ip)

```

```sh
INGRESS_PRIVATE_IP=$(terraform output -raw worker_private_ip)
echo "Egress Worker Private IP: $EGRESS_PRIVATE_IP"
INGRESS_PUBLIC_IP=$(terraform output -raw worker_public_ip)
echo "Worker Public IP: $INGRESS_PUBLIC_IP"

# Copy and paste this into your egress worker VM
cat > worker_egress.hcl << EOF 
disable_mlock = true

listener "tcp" {
  address = "0.0.0.0:9202"
  purpose = "proxy"
}

worker {
  initial_upstreams = ["$INGRESS_PUBLIC_IP:9202"] 
  auth_storage_path = "/home/ubuntu/boundary/worker2"
  tags {
    type = ["worker2", "downstream"]
  }
}
EOF
```

```sh
# Start the downstream Boundary worker
# Start the Boundary worker
boundary server -config="/home/ubuntu/boundary/worker.hcl"

==> Boundary server configuration:

                               Cgo: disabled
                        Listener 1: tcp (addr: "0.0.0.0:9202", max_request_duration: "1m30s", purpose: "proxy")
                         Log Level: info
                             Mlock: supported: true, enabled: false
                           Version: Boundary v0.19.3+ent
                       Version Sha: 9d1757fb5c3eeb8449da324aa62a2dfa158a82ed
        Worker Auth Current Key Id: ivory-preformed-tightrope-routine-omega-bats-preppy-congrats
  Worker Auth Registration Request: GzusqckarbczHoLGQ4UA25uSQjnWZxHf4GQqcze38DjWkXsHNFMgmPa2DYMcbbzXxeJU63veaposcVQ8hmZMeEz5ND4mf3G9U5dFr2ChGsXDtqQdJkwMe35mfC8X1Jsye8sdvYZftH4KQmJVw7rn8WKX9M9gsTwhUYxDgbVFcGeNsv6KUqxAVd1vA6XVmC7TaUdxKrobvppP6tYMKzzAg3WTnpSu1cZ3Yy2Mee88M3gh3hBxECCJ7EpeNDhYFPqZcTxz9C4GtM7JfggMdteBGX7M2rhEbQWDGj45LHpcQk
          Worker Auth Storage Path: /home/ubuntu/boundary/worker2
          Worker Public Proxy Addr: 0.0.0.0:9202
```

```sh
echo "HCP Boundary Address: $BOUNDARY_ADDR"
WORKER_TOKEN="GzusqckarbczHoLGQ4UA25uSQjnWZxHf4GQqcze38DjWkXsHNFMgmPa2DYMcbbzXxeJU63veaposcVQ8hmZMeEz5ND4mf3G9U5dFr2ChGsXDtqQdJkwMe35mfC8X1Jsye8sdvYZftH4KQmJVw7rn8WKX9M9gsTwhUYxDgbVFcGeNsv6KUqxAVd1vA6XVmC7TaUdxKrobvppP6tYMKzzAg3WTnpSu1cZ3Yy2Mee88M3gh3hBxECCJ7EpeNDhYFPqZcTxz9C4GtM7JfggMdteBGX7M2rhEbQWDGj45LHpcQk"
boundary workers create worker-led -worker-generated-auth-token=$WORKER_TOKEN # Make sure you are authenticated
```

```sh
# Update target to add an egress worker filter that searches for workers that have the tag "downstream"
boundary targets update tcp -id $(terraform output -raw azure_database_target_id) -egress-worker-filter='"downstream" in "/tags/type"'
```

```sh
boundary targets update tcp -id $(terraform output -raw azure_database_target_id) -ingress-worker-filter='"upstream" in "/tags/type"'
```

```sh
boundary connect ssh -target-id $(terraform output -raw azure_database_target_id) -- -l ubuntu -i booundary_vm_key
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

### HCPB-005 MSSQL database access with dynamic credentials from Vault

```sh
# Integrate with Vault
VAULT_ADDR= "https://vault-cluster-public-vault-a71d51f3.a6c54b84.z1.hashicorp.cloud:8200" # Update Vault address here
VAULT_TOKEN=
VAULT_NAMESPACE=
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
