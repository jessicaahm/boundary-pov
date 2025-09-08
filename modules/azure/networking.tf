# Create VNET and subnets using Azure VNet module
module "vnet" {
  source  = "Azure/vnet/azurerm"
  version = "4.1.0"  # Compatible with azurerm 3.x
  depends_on = [module.controller-nsg,module.database-nsg,module.ingress-nsg]

  resource_group_name = var.resource_group_name
  vnet_location       = var.location
  vnet_name           = "boundary-vnet"
  address_space       = [var.vnet_address_space]
  
  subnet_prefixes = var.subnet_prefixes
  subnet_names    = ["public-subnet", "private-subnet","boundary-subnet","db-subnet","boundary-lb-subnet"]

  # Service endpoints for each subnet
  subnet_service_endpoints = {
    public-subnet   = ["Microsoft.KeyVault"]
    private-subnet  = ["Microsoft.KeyVault"]
    boundary-subnet = ["Microsoft.KeyVault","Microsoft.Sql"]
    db-subnet       = ["Microsoft.KeyVault","Microsoft.Storage"]
    boundary-lb-subnet = ["Microsoft.KeyVault"]
  }

  subnet_delegation = {
    "db-subnet" = {
      "postgresql-delegation" = {
        service_name = "Microsoft.DBforPostgreSQL/flexibleServers"
        service_actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      }
    }
  }
  
  nsg_ids =  {
    public-subnet  = module.ingress-nsg.network_security_group_id
    private-subnet = module.ingress-nsg.network_security_group_id
    boundary-subnet = module.controller-nsg.network_security_group_id 
    db-subnet = module.database-nsg.network_security_group_id
    boundary-lb-subnet = module.controllerlb-nsg.network_security_group_id #boundary cluster LB subnet
  }
  
  use_for_each = true
}

# Public IP for Boundary API Load Balancer with DNS label
resource "azurerm_public_ip" "boundary_api_lb" {
  name                = "boundary-api-lb-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "${var.friendly_name_prefix}-boundary-api"  # Creates FQDN
  
  tags = {
    Environment = "boundary-pov"
    Purpose     = "Boundary API Load Balancer"
  }
}

# Create Public IP for NAT Gateway
resource "azurerm_public_ip" "nat_gateway" {
  name                = "${var.friendly_name_prefix}-nat-gateway-pip"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"]

  tags = {
    Environment = "boundary-pov"
    Purpose     = "NAT Gateway"
  }
}

# Create NAT Gateway
resource "azurerm_nat_gateway" "boundary" {
  name                    = "${var.friendly_name_prefix}-nat-gateway"
  location                = var.location
  resource_group_name     = var.resource_group_name
  sku_name                = "Standard"
  idle_timeout_in_minutes = 10
  zones                   = ["1"]

  tags = {
    Environment = "boundary-pov"
    Purpose     = "Outbound Internet Access"
  }
}

# Associate Public IP with NAT Gateway
resource "azurerm_nat_gateway_public_ip_association" "boundary" {
  nat_gateway_id       = azurerm_nat_gateway.boundary.id
  public_ip_address_id = azurerm_public_ip.nat_gateway.id
}

# Associate NAT Gateway with boundary-subnet (where controllers are)
resource "azurerm_subnet_nat_gateway_association" "boundary" {
  subnet_id      = module.vnet.vnet_subnets_name_id["boundary-subnet"]
  nat_gateway_id = azurerm_nat_gateway.boundary.id
}
