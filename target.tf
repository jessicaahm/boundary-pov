# Create virtual machine for database target
resource "azurerm_linux_virtual_machine" "target_vm" {
  name                  = "target-vm"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  network_interface_ids = [azurerm_network_interface.target_nic.id]
  size                  = "Standard_D2s_v6" # DS is general purpose compute instance size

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

