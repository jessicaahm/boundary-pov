# Create public IP for Bastion host
resource "azurerm_public_ip" "bastion" {
  name                = "bastion-public-ip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"

 # Enable native client support for Azure CLI SSH
  
  tags = {
    Environment = "boundary-pov"
    Purpose     = "Bastion"
  }
}

# Required by Azure for Bastion
resource "azurerm_subnet" "bastion_subnet" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = var.resource_group_name
  virtual_network_name = module.vnet.vnet_name
  address_prefixes     = [var.bastion_address_prefix]
}

# Set up Bastion Host
resource "azurerm_bastion_host" "bastion" {
  name                = "bastion"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

   # Enable native client support for Azure CLI SSH
  tunneling_enabled    = true

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.bastion_subnet.id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }
}