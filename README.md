# Deploy Enterprise Boundary

**Bootstrap**
https://registry.terraform.io/modules/hashicorp/bootstrap-hvd/boundary/latest

**Networking**

Networking diagram available in [Enterprise link](https://developer.hashicorp.com/boundary/docs/install-boundary/architecture/system-requirements)

|NSG|Type|Description|Flow|Source|Destination|Source Ports|Dest Ports|protocol|
|---|----|-----------|----|------|-----------|------------|----------|--------|
|controllerlb-nsg|Inbound|Request distribution|Client -> Controller LB|0.0.0.0/0|{boundary-lb-subnet}|443|443|tcp|
|controller-nsg|Inbound|Boundary API|Controller LB -> Controller|{boundary-lb-subnet}|{boundary-subnet}|9200|9200|tcp
|controller-nsg|Inbound|Healthcheck|Controller LB -> Controller|{boundary-lb-subnet}|{boundary-subnet}|9203|9203|tcp
|controllerlb2-nsg|Inbound|Session authorization, credentials, etc|Ingress Worker -> Controller / controllerlb (internal)|{public-subnet}|{boundary-subnet}|9201|9201|tcp
|database-nsg|Inbound|Storing System state|Controller -> PostgreSQL|{boundary-subnet}|{db-subnet}|5432|5432|tcp
|ingress-nsg|Inbound|Session proxying|Client -> Ingress Worker|0.0.0.0/0|{public-subnet}|9202|9202|tcp
|ingress-nsg|Inbound|Session proxing|Ingress Worker -> Boundary target|{private-subnet}|{private-subnet}|various|various|tcp

**troubleshooting**

```sh
# If apply terraform again you may need to grant terraform user access to the key vault. Every run will overwrite the access policy.

$OBJECT_ID = $(az ad signed-in-user show --query id --output tsv)

az keyvault set-policy \
  --name "pov-boundary-con" \
  --object-id $OBJECT_ID \
  --key-permissions get list create delete update import backup restore recover purge getrotationpolicy setrotationpolicy \
  --secret-permissions get list set delete backup restore recover purge

az keyvault set-policy \
--name "pov-boundary-work" \
--object-id $OBJECT_ID \
--key-permissions get list create delete update import backup restore recover purge getrotationpolicy setrotationpolicy \
--secret-permissions get list set delete backup restore recover purge

terraform import 'module.boundary_controller.azurerm_key_vault_access_policy.admin_controller' '/subscriptions/f16f437d-addb-4016-b48a-76d7258c8146/resourceGroups/boundary-pov/providers/Microsoft.KeyVault/vaults/pov-boundary-con/objectId/${OBJECT_ID}'

terraform import 'module.boundary_controller.azurerm_key_vault_access_policy.admin_worker' '/subscriptions/f16f437d-addb-4016-b48a-76d7258c8146/resourceGroups/boundary-pov/providers/Microsoft.KeyVault/vaults/pov-boundary-work/objectId/${OBJECT_ID}'

# Get instance 0 (first instance)
VMSS_ID=$(az vmss list-instances \
  --resource-group "boundary-pov" \
  --name "pov-boundary-controller-vmss" \
  --query "[0].id" \
  --output tsv)
  
# Access Bastion Host
az network bastion ssh \
  --resource-group "boundary-pov" \
  --name "bastion" \
  --target-resource-id $VMSS_ID \
  --auth-type "ssh-key" \
  --username "boundaryadmin" \
  --ssh-key "./ssh/boundary_key"
```

```sh
az network lb probe list --lb-name "pov-boundary-api-lb" --resource-group "boundary-pov"
az network lb probe show --name "boundary-api-controller-lb-probe" --lb-name "pov-boundary-api-lb" --resource-group "boundary-pov"
# Check if backend instances are healthy
az network lb address-pool show \
  --resource-group "boundary-pov" \
  --lb-name "pov-boundary-api-lb" \
  --name "pov-boundary-api-lb-backend"

openssl verify -CApath boundary.d/tls/bundle.pem boundary.d/tls/
sudo cp boundary.d/tls/bundle.pem /usr/local/share/ca-certificates/

boundary scopes create -name 'org' -scope-id 'global' \
  -recovery-config ./recover.hcl \
  -skip-admin-role-creation \
  -skip-default-role-creation

boundary scopes create -name 'project' -scope-id "o_tUvufPkW3a" \
  -recovery-config /tmp/recovery.hcl \
  -skip-admin-role-creation \
  -skip-default-role-creation



boundary auth-methods create password \
  -recovery-config recover.hcl \
  -scope-id <org_scope_id> \
  -name 'my_method' \
  -description 'My password auth method'

```