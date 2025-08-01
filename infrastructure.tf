locals {
  vnet_address_space = "10.0.0.0/16" #10.0.255.55
  region = "westus2"
}

# Create resource group in westus2
resource "azurerm_resource_group" "rg" {
  name     = "boundary-demo-infrastructure"
  location = local.region
}

# Create VNET
resource "azurerm_virtual_network" "vnet" {
  address_space       = [local.vnet_address_space]
  location            = local.region
  name                = "boundary-target-vnet"
  resource_group_name = azurerm_resource_group.rg.name
}

# Create public IPs
resource "azurerm_public_ip" "my_boundary_public_ip" {
  name                = "BoundaryTargetIP"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"] # Optional: specify availability zone)
}

# Create Network Security Group and rule
resource "azurerm_network_security_group" "boundary_nsg" {
  name                = "boundary-nsg"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "SSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}


# Create public subnets
resource "azurerm_subnet" "public_subnet" {
  name                = "boundary-subnet"
  resource_group_name = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes    = ["10.0.1.0/24"] # Adjust as needed
}

# Create a nic
resource "azurerm_network_interface" "target_nic" {
  name                = "my-bounary-linux-target-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "my-bounary-linux-target-nic-ip-config"
    subnet_id                     = azurerm_subnet.public_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.my_boundary_public_ip.id
  }

  tags = {
    environment = "my-demo-env"
  }
}

# Create a nic
resource "azurerm_network_interface" "boundary_nic" {
  name                = "my-bounary-linux-worker-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "my-bounary-linux-worker-nic-ip-config"
    subnet_id                     = azurerm_subnet.public_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.my_boundary_public_ip.id
  }

  tags = {
    environment = "boundary-worker"
  }
}


# Connect the security group to the network interface
resource "azurerm_network_interface_security_group_association" "example" {
  network_interface_id      = azurerm_network_interface.target_nic.id
  network_security_group_id = azurerm_network_security_group.boundary_nsg.id
}

# Create virtual machine
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "boundary-vm"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  network_interface_ids = [azurerm_network_interface.target_nic.id]
  size                  = "Standard_D2s_v6" # DS is general purpose compute instance size

  os_disk {
    name                 = "my-bounary-linux-target-os-disk"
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

