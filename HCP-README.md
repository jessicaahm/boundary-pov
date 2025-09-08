**Worker Pre-requisite**

> Note: If SKU is not available run the following command to get available SKU in azure 
> `az vm list-skus --location eastus --size Standard_D --all --output table`


- Create HCP Boundary with Admin Access
- Generate SSH Keys

**Worker Access**

Access Worker from Bastion Host via
```sh

# Set correct permissions for private key
chmod 600 ./ssh/boundary_key

# Access Bastion Host
az network bastion ssh \
  --resource-group "boundary-pov" \
  --name "bastion" \
  --target-resource-id "/subscriptions/f16f437d-addb-4016-b48a-76d7258c8146/resourceGroups/boundary-pov/providers/Microsoft.Compute/virtualMachineScaleSets/pov-boundary-worker-vmss/virtualMachines/0" \
  --auth-type "ssh-key" \
  --username "boundaryadmin" \
  --ssh-key "./ssh/boundary_key"
```

**Networking**

Networking diagram available in [HCP link](https://developer.hashicorp.com/hcp/docs/boundary/self-managed-workers) . 
[Enterprise link]()

|Type|Description|Source|Destination|Source Ports|Dest Ports|
|----|-----------|------|-----------|------------|----------|
|Inbound |user -> ingress worker|{client_ip_prefix}|{network1_address_prefix}|9202|9202|
|Outbound|ingress worker -> HCP Control Plane|{network1_address_prefix}|*|9202|9202|
|Outbound|egress worker -> ingress worker|{network2_address_prefix}|{network1_address_prefix}|9202|9202|
|Outbound|egress worker -> target (only required if in different nsg)|-|-|-|-|