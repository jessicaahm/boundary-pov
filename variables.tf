###############################
##      NETWORKING           ##
###############################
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

variable "client_ip_prefix" {
  type        = string
  description = "Client IP address prefix for NSG rules"
}

variable "bastion_address_prefix" {
  type        = string
  description = "Bastion address prefix for NSG rules"
}

###############################
##           AZURE           ##
###############################
variable "subscription_id" {
  type = string
  description = "Azure subscription ID"
}

###############################
##          WORKER           ##
###############################
variable "friendly_name_prefix" {
  type        = string
  description = "Friendly name prefix for uniquely naming Azure resources. This should be unique across all deployments"

  validation {
    condition     = can(regex("^[[:alnum:]]+$", var.friendly_name_prefix)) && length(var.friendly_name_prefix) < 13
    error_message = "Value can only contain alphanumeric characters and must be less than 13 characters."
  }
}

variable "vm_ssh_public_key" {
  type        = string
  description = "SSH public key for VMs in VMSS."
  default     = null
}

variable "vm_sku" {
  type        = string
  description = "SKU for VM size for the VMSS. Regions may have different skus available"
  default     = "Standard_D2s_v5"

  validation {
    condition     = can(regex("^[A-Za-z0-9_]+$", var.vm_sku))
    error_message = "Value can only contain alphanumeric characters and underscores."
  }
}

###############################
##    HCP BOUNDARY           ##
###############################
variable "hcp_boundary_cluster_id" {
  type        = string
  description = "HCP Boundary Cluster ID"
}

###############################
##  BOOTSTRAP BOUNDARY       ##
###############################

variable "boundary_admin" {
  type        = string
  description = "Friendly name prefix for resource naming"
}

variable "boundary_pwd" {
  type        = string
  sensitive   = true
  description = "Friendly name prefix for resource naming"
}

###############################
##         CONTROLLER        ##
###############################
variable "create_resource_group" {
  type        = bool
  description = "Boolean to create a new Resource Group for this boundary deployment."
  default     = false #modify to write to the same resource group
}

variable "additional_package_names" {
  type        = set(string)
  description = "List of additional repository package names to install"
  default     = []
}

variable "boundary_license_reporting_opt_out" {
  type        = bool
  description = "Boolean to opt out of license reporting."
  default     = false
}

variable "boundary_tls_disable" {
  type        = bool
  description = "Boolean to disable TLS for boundary."
  default     = false
}

variable "boundary_version" {
  type        = string
  description = "Version of Boundary to install."
  default     = "0.17.1+ent"
  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+\\+ent$", var.boundary_version))
    error_message = "Value must be in the format 'X.Y.Z+ent'."
  }
}
variable "boundary_fqdn" {
  type        = string
  description = "Fully qualified domain name of boundary instance. This name should resolve to the load balancer IP address and will be what clients use to access boundary."
}

#Networking
variable "api_lb_is_internal" {
  type        = bool
  description = "Boolean to create an internal or external Azure Load Balancer for boundary."
  default     = false
}

variable "api_lb_private_ip" {
  type        = string
  description = "Private IP address for internal Azure Load Balancer. Only valid when `lb_is_internal` is `true`."
  default     = null
  validation {
    condition     = var.api_lb_is_internal ? var.api_lb_private_ip != null : true
    error_message = "Private IP address must be provided when `api_lb_is_internal` is `true`."
  }
}

variable "cluster_lb_private_ip" {
  type        = string
  description = "Private IP address for internal Azure Load Balancer."
}

# Key Vault
variable "key_vault_cidr_allow_list" {
  type        = list(string)
  description = "List of CIDR blocks to allow access to the Key Vault. This should be the public IP address of the machine running the Terraform deployment."
  default     = []
}

variable "create_boundary_controller_key_vault" {
  type        = bool
  description = "Boolean to create a Key Vault for Boundary Controller."
  default     = true
}

variable "create_boundary_controller_root_key" {
  type        = bool
  description = "Boolean to create a root key in the Boundary Controller Key Vault."
  default     = true
}

variable "create_boundary_controller_recovery_key" {
  type        = bool
  description = "Boolean to create a recovery key in the Boundary Controller Key Vault."
  default     = true
}

variable "create_boundary_worker_key_vault" {
  type        = bool
  description = "Boolean to create a Key Vault for Boundary Worker."
  default     = true
}

variable "create_boundary_worker_key" {
  type        = bool
  description = "Boolean to create the worker key."
  default     = true
}
