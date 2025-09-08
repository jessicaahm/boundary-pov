##################NETWORKING##################
variable "vnet_address_space" {
  type        = string
  description = "IP Range for VNET"
}

variable "subnet_prefixes" {
    type        = list(string)
    description = "IP Range for subnets"
}

variable "resource_group_name" {
  type        = string
  description = "Name of the resource group"
}

variable "location" {
  type        = string
  description = "Name of the resource group"
}

##################SECURITY GROUP##################

variable "network1_address_prefix" {
  type        = string
  description = "Network1 address prefix for NSG rules"
}

variable "network2_address_prefix" {
  type        = string
  description = "Network2 address prefix for NSG rules"
}

variable "boundary-lb_address_prefix" {
  type        = string
  description = "Boundary Controller Load Balancer address prefix for NSG rules"
}

variable "boundary_address_prefix" {
  type        = string
  description = "Boundary Controller Load Balancer address prefix for NSG rules"
}

variable "db_address_prefix" {
  type        = string
  description = "Database address prefix for NSG rules"
}

variable "bastion_address_prefix" {
  type        = string
  description = "Bastion address prefix for NSG rules"
}

variable "client_ip_prefix" {
  type        = string
  description = "Client IP address prefix for NSG rules"
}

variable "friendly_name_prefix" {
  type        = string
  description = "Friendly name prefix for resource naming"
}