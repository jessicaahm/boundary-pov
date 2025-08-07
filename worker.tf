# Create public IPs
resource "azurerm_public_ip" "worker_public_ip" {
  name                = "BoundaryWorkerTargetIP"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"] # Optional: specify availability zone)
}

resource "azurerm_public_ip" "my_boundary_public_ip_2" {
  name                = "BoundaryTargetIP2"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"] # Optional: specify availability zone)
}


# Create a nic
resource "azurerm_network_interface" "worker_nic" {
  name                = "my-bounary-linux-worker-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "my-bounary-linux-worker-nic-ip-config"
    subnet_id                     = azurerm_subnet.public_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.worker_public_ip.id
  }

  tags = {
    environment = "boundary-worker"
  }
}

# Create network interface for egress worker in private subnet
resource "azurerm_network_interface" "egress_worker_nic" {
  name                = "boundary-egress-worker-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "egress-worker-nic-config"
    subnet_id                     = azurerm_subnet.private_subnet.id
    private_ip_address_allocation = "Dynamic"
    
    public_ip_address_id          = azurerm_public_ip.my_boundary_public_ip_2.id # No public IP for egress worker (private subnet). To be remove. This is just for agent configuration
  }

  tags = {
    environment = "egress-worker"
    worker-type = "egress"
  }
}

# Create virtual machine
resource "azurerm_linux_virtual_machine" "ingress_vm" {
  name                  = "worker-ingress-vm"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  network_interface_ids = [azurerm_network_interface.worker_nic.id]
  size                  = "Standard_D2s_v6" # DS is general purpose compute instance size

  # Add cloud-init script to install Boundary
  custom_data = base64encode(<<-EOF
#cloud-config
package_update: true
packages:
  - curl
  - gnupg
  - lsb-release

runcmd:
  - echo "Starting cloud-init script at $(date)" > /tmp/boundary-setup.log
  - mkdir -p /home/ubuntu/boundary
  - echo "Created /home/ubuntu/boundary directory" >> /tmp/boundary-setup.log
  - cd /home/ubuntu/boundary
  - chown ubuntu:ubuntu /home/ubuntu/boundary
  - chmod 755 /home/ubuntu/boundary
  - echo "Set permissions on boundary directory" >> /tmp/boundary-setup.log
  - curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
  - echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/hashicorp.list
  - apt update
  - apt install boundary-enterprise -y
  - echo "Installed Boundary Enterprise" >> /tmp/boundary-setup.log
  - echo "Boundary Enterprise installation completed at $(date)" > /home/ubuntu/boundary/install.log
  - chown ubuntu:ubuntu /home/ubuntu/boundary/install.log
  - mkdir -p /home/ubuntu/boundary/worker1
  - touch /home/ubuntu/boundary/worker.hcl
  - echo "Created worker.hcl file" >> /tmp/boundary-setup.log
  - chown -R ubuntu:ubuntu /home/ubuntu/boundary
  - chmod 644 /home/ubuntu/boundary/worker.hcl

EOF
  )

  os_disk {
    name                 = "my-bounary-linux-ingress-worker-os-disk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS" #Standard general-purpose v2	
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  computer_name  = "hostname"
  admin_username = "ubuntu"

  admin_ssh_key {
    username   = "ubuntu"
    public_key = azapi_resource_action.ssh_public_key_gen.output.publicKey
  }

  tags = {
    service-type = "ingress-worker"
  }
}

# Create virtual machine for egress worker
resource "azurerm_linux_virtual_machine" "egresss_vm" {
  name                  = "worker-egress-vm"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  network_interface_ids = [azurerm_network_interface.egress_worker_nic.id]
  size                  = "Standard_D2s_v6" # DS is general purpose compute instance size

  # Add cloud-init script to install Boundary
  custom_data = base64encode(<<-EOF
#cloud-config
package_update: true
packages:
  - curl
  - gnupg
  - lsb-release

runcmd:
  - echo "Starting cloud-init script at $(date)" > /tmp/boundary-setup.log
  - mkdir -p /home/ubuntu/boundary
  - echo "Created /home/ubuntu/boundary directory" >> /tmp/boundary-setup.log
  - cd /home/ubuntu/boundary
  - chown ubuntu:ubuntu /home/ubuntu/boundary
  - chmod 755 /home/ubuntu/boundary
  - echo "Set permissions on boundary directory" >> /tmp/boundary-setup.log
  - curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
  - echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/hashicorp.list
  - apt update
  - apt install boundary-enterprise -y
  - echo "Installed Boundary Enterprise" >> /tmp/boundary-setup.log
  - echo "Boundary Enterprise installation completed at $(date)" > /home/ubuntu/boundary/install.log
  - chown ubuntu:ubuntu /home/ubuntu/boundary/install.log
  - mkdir -p /home/ubuntu/boundary/worker
  - touch /home/ubuntu/boundary/worker.hcl
  - echo "Created worker.hcl file" >> /tmp/boundary-setup.log
  - chown -R ubuntu:ubuntu /home/ubuntu/boundary
  - chmod 644 /home/ubuntu/boundary/worker.hcl

EOF
  )

  os_disk {
    name                 = "my-bounary-linux-egress-worker-os-disk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS" #Standard general-purpose v2	
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  computer_name  = "hostname"
  admin_username = "ubuntu"

  admin_ssh_key {
    username   = "ubuntu"
    public_key = azapi_resource_action.ssh_public_key_gen.output.publicKey
  }

  tags = {
    service-type = "egress-worker"
  }
}

# Output the worker VM public IP address
output "worker_public_ip" {
  value       = azurerm_public_ip.worker_public_ip.ip_address
  description = "Public IP address of the Boundary worker VM"
}

output "worker_private_ip" {
  value       = azurerm_network_interface.worker_nic.private_ip_address
  description = "Private IP address of the ingress worker VM"
}

output "egress_worker_private_ip" {
  value       = azurerm_network_interface.egress_worker_nic.private_ip_address
  description = "Private IP address of the ingress worker VM"
}

output "egress_worker_public_ip" {
  value       = azurerm_public_ip.my_boundary_public_ip_2.ip_address
  description = "Public IP address of the Boundary worker VM"
}