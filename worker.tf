# Create public IPs
resource "azurerm_public_ip" "my_boundary_worker_public_ip" {
  name                = "BoundaryTargetIP"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"] # Optional: specify availability zone)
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
    public_ip_address_id          = azurerm_public_ip.my_boundary_worker_public_ip.id
  }

  tags = {
    environment = "boundary-worker"
  }
}

# Create Network Security Group and rule
resource "azurerm_network_security_group" "boundary_worker_nsg" {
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
    destination_port_range     = "9202"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

