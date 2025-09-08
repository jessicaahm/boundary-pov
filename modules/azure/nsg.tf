# Create NSG
module "ingress-nsg" {
  source  = "Azure/network-security-group/azurerm"
  version = "4.1.0"
  resource_group_name = var.resource_group_name
  security_group_name   = "ingressworker-nsg"
  location = var.location
  custom_rules = [
    { 
      name                   = "user-worker"
      priority               = 201
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "9202"
      source_address_prefix  = var.client_ip_prefix
      description            = "client to ingress worker"
    },
    {
      name                   = "ingress-boundary"
      priority               = 202
      direction              = "Outbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "9202"
      destination_address_prefix  = "*"
      description            = "ingress to hcp boundary"
    },
    {
      name                   = "keyvault-access"
      priority               = 203
      direction              = "Outbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "443"
      source_address_prefix  = "*"
      destination_address_prefix = "AzureKeyVault"
      description            = "Allow HTTPS to Azure KeyVault service endpoints"
    },
    {
      name                   = "allow-ssh"
      priority               = 205
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "22"
      source_address_prefix  = "10.0.3.224/27"
      description            = "Allow SSH from 10.0.3.224/27 (bastion subnet)"
    }
  ]
}

# NSG for controller lb
module "controllerlb-nsg" {
  source  = "Azure/network-security-group/azurerm"
  version = "4.1.0"
  resource_group_name = var.resource_group_name
  security_group_name = "controllerlb-nsg"
  location = var.location
  custom_rules = [
    { 
      name                   = "client-worker"
      priority               = 201
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "443" #controllerlb
      source_address_prefix  = var.client_ip_prefix
      destination_address_prefix = var.boundary-lb_address_prefix
      description            = "client to controller LB"
    },
    { 
      name                   = "client-worker"
      priority               = 201
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "443" #controllerlb
      source_address_prefix  = var.client_ip_prefix
      destination_address_prefix = var.boundary-lb_address_prefix
      description            = "client to controller LB"
    }
  ]
}

# NSG for controller
module "controller-nsg" {
  source  = "Azure/network-security-group/azurerm"
  version = "4.1.0"
  resource_group_name = var.resource_group_name
  security_group_name = "controller-nsg"
  location = var.location
  custom_rules = [
    {
      name                   = "controllerlb-controller"
      priority               = 201
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "9200"  #controller
      source_address_prefix  = var.boundary-lb_address_prefix
      destination_address_prefix = var.boundary_address_prefix
      description            = "controller LB to controller"
    },
     {
      name                   = "controllerlb-controller-healthcheck"
      priority               = 202
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "9203" 
      source_address_prefix  = var.boundary-lb_address_prefix
      destination_address_prefix = var.boundary_address_prefix
      description            = "controller LB to controller (Healthcheck)"
    },
    {
      name                   = "allow-ssh"
      priority               = 205
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      destination_port_range = "22"
      source_address_prefix  = var.bastion_address_prefix
      description            = "Allow SSH from 10.0.3.224/27 (bastion subnet)"
    }
  ]
}

# NSG for controller
module "database-nsg" {
  source  = "Azure/network-security-group/azurerm"
  version = "4.1.0"
  resource_group_name = var.resource_group_name
  security_group_name = "database-nsg"
  location = var.location
  custom_rules = [
    {
      name                   = "controller-db"
      priority               = 201
      direction              = "Inbound"
      access                 = "Allow"
      protocol               = "Tcp"
      source_port_range      = "5432" #controller
      destination_port_range = "5432"  #postgreSQL
      source_address_prefix  = var.boundary_address_prefix
      destination_address_prefix = var.db_address_prefix
      description            = "controller to database"
    }
  ]
}