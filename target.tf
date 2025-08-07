# Create network interface for target in private subnet
resource "azurerm_network_interface" "target_nic" {
  name                = "target-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "target-nic-config"
    subnet_id                     = azurerm_subnet.private_subnet.id
    private_ip_address_allocation = "Dynamic"    
  }

  tags = {
    environment = "target"
    worker-type = "egress"
  }
}

# Create virtual machine for database target
resource "azurerm_linux_virtual_machine" "target_vm" {
  name                  = "target-vm"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  network_interface_ids = [azurerm_network_interface.target_nic.id]
  size                  = "Standard_D2s_v6" # DS is general purpose compute instance size

  # Add cloud-init script to install gnome-terminal, Docker Desktop, and MSSQL
  custom_data = base64encode(<<-EOF
#cloud-config
package_update: true
packages:
  - gnome-terminal
  - curl

runcmd:
  - echo "Installing Microsoft SQL Server..." >> /tmp/install.log
  - wget -qO- https://packages.microsoft.com/keys/microsoft.asc | sudo apt-key add - >> /tmp/install.log 2>&1
  - sudo add-apt-repository "$(wget -qO- https://packages.microsoft.com/config/ubuntu/22.04/mssql-server-2022.list)" >> /tmp/install.log 2>&1
  - sudo apt-get update >> /tmp/install.log 2>&1
  - sudo apt-get install -y mssql-server >> /tmp/install.log 2>&1
  - echo "MSSQL Server installation completed at $(date)" >> /tmp/install.log
  - echo "Configuring MSSQL Server..." >> /tmp/install.log
  - sudo MSSQL_SA_PASSWORD='BoundaryDemo123!' MSSQL_PID='evaluation' /opt/mssql/bin/mssql-conf -n setup accept-eula >> /tmp/install.log 2>&1
  - sudo systemctl enable mssql-server >> /tmp/install.log 2>&1
  - sudo systemctl start mssql-server >> /tmp/install.log 2>&1
  - echo "Installing MSSQL Tools..." >> /tmp/install.log
  - curl https://packages.microsoft.com/keys/microsoft.asc | sudo apt-key add - >> /tmp/install.log 2>&1
  - curl https://packages.microsoft.com/config/ubuntu/22.04/prod.list | sudo tee /etc/apt/sources.list.d/msprod.list >> /tmp/install.log 2>&1
  - sudo apt-get update >> /tmp/install.log 2>&1
  - sudo ACCEPT_EULA=Y apt-get install -y mssql-tools unixodbc-dev >> /tmp/install.log 2>&1
  - echo 'export PATH="$PATH:/opt/mssql-tools/bin"' >> /home/ubuntu/.bashrc
  - echo 'export PATH="$PATH:/opt/mssql-tools/bin"' >> /home/ubuntu/.profile
  - echo "MSSQL installation and configuration completed at $(date)" >> /tmp/install.log
EOF
  )

  os_disk {
    name                 = "target-os-disk"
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
    service-type = "database"
  }
}

# Output the target VM private IP address
output "target_vm_private_ip" {
  value       = azurerm_network_interface.target_nic.private_ip_address
  description = "Private IP address of the target database VM"
}

