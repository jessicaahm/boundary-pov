resource "azurerm_resource_group" "boundaryrg" {
  name     = var.resource_group_name
  location = var.location
}

module "networking" {
  source = "./modules/azure"
  
  location                = var.location
  resource_group_name     = azurerm_resource_group.boundaryrg.name
  vnet_address_space      = var.vnet_address_space
  subnet_prefixes         = var.subnet_prefixes
  network1_address_prefix = var.network1_address_prefix
  network2_address_prefix = var.network2_address_prefix
  client_ip_prefix        = var.client_ip_prefix
  boundary-lb_address_prefix = var.boundary-lb_address_prefix
  boundary_address_prefix = var.boundary_address_prefix
  db_address_prefix       = var.db_address_prefix
  friendly_name_prefix    = var.friendly_name_prefix
  bastion_address_prefix  = var.bastion_address_prefix
}

module "boundary_controller" {
  source = "./modules/controller"
  depends_on = [module.networking]  # Ensure networking is created first]

  # Common
  friendly_name_prefix  = var.friendly_name_prefix
  location              = var.location
  resource_group_name   = var.resource_group_name
  create_resource_group = var.create_resource_group

  # Pre-requisites
  prereqs_key_vault_name                           = module.networking.keyvault_name
  prereqs_key_vault_id                             = module.networking.keyvault_id
  prereqs_key_vault_rg_name                        = var.resource_group_name
  boundary_license_key_vault_secret_id             = module.networking.boundary_license_secret_id
  boundary_tls_cert_key_vault_secret_id            = module.networking.boundary_tls_cert_secret_id
  boundary_tls_privkey_key_vault_secret_id         = module.networking.boundary_tls_key_secret_id
  boundary_tls_ca_bundle_key_vault_secret_id       = module.networking.boundary_ca_bundle_secret_id
  boundary_database_password_key_vault_secret_name = module.networking.boundary_database_password_key_vault_secret_name

  # Boundary configuration settings
  boundary_fqdn = var.boundary_fqdn

  vnet_id               = module.networking.vnet_id
  api_lb_is_internal    = var.api_lb_is_internal
  api_lb_private_ip     = var.api_lb_private_ip
  api_lb_subnet_id      = module.networking.subnet_ids[0]
  cluster_lb_subnet_id  = module.networking.subnet_ids[0]
  cluster_lb_private_ip = var.cluster_lb_private_ip
  db_subnet_id          = module.networking.subnet_ids[2]
  controller_subnet_id  = module.networking.subnet_ids[1]
  worker_subnet_id      = module.networking.subnet_ids[4]

  # DNS (optional)
#   create_boundary_public_dns_record = var.create_boundary_public_dns_record
#   public_dns_zone_name              = var.public_dns_zone_name
#   public_dns_zone_rg                = var.public_dns_zone_rg

  # Compute
#   vm_enable_boot_diagnostics = var.vm_enable_boot_diagnostics
  vm_sku                     = var.vm_sku
#   vmss_vm_count              = var.vmss_vm_count
  vm_ssh_public_key          = var.vm_ssh_public_key
#   vmss_availability_zones    = var.vmss_availability_zones

  #Key Vault
  key_vault_cidr_allow_list = var.key_vault_cidr_allow_list
}

# Boostrap
data "azurerm_client_config" "current" {}

resource "local_file" "recovery_config" {
  filename        = "recovery.hcl"
  file_permission = "0600"
  content         = <<-EOF
    kms "azurekeyvault" {
      purpose    = "recovery"
      tenant_id  = "${data.azurerm_client_config.current.tenant_id}"
      vault_name = "${module.boundary_controller.created_boundary_controller_key_vault_name}"
      key_name   = "${module.boundary_controller.created_boundary_recovery_key_name}"
    }
  EOF

}

output "next_steps" {
  value = <<-EOF
    export BOUNDARY_RECOVERY_CONFIG=$${PWD}/recovery.hcl
  EOF
}

# module "boundary_worker" {
#   source = "./modules/worker"

#   # Common
#   friendly_name_prefix    = var.friendly_name_prefix
#   location                = var.location
#   resource_group_name     = azurerm_resource_group.boundaryrg.name
#   create_resource_group   = false  # Don't create a new RG, use existing one

#   # Boundary configuration settings
#   hcp_boundary_cluster_id = var.hcp_boundary_cluster_id

#   # Networking
#   worker_subnet_id = module.networking.subnet_ids[0]  # public subnet / network1

#   # Compute
#   vm_ssh_public_key          = var.vm_ssh_public_key
#   vm_sku                     = var.vm_sku
# } 