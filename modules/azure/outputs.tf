# Outputs from the networking and NSG module

output "boundary_lb_public_ip_fqdn" {
  description = "FQDN of the boundary API load balancer public IP"
  value       = azurerm_public_ip.boundary_api_lb.fqdn
}

output "boundary_lb_public_ip_id" {
  description = "ID of the boundary API load balancer public IP"
  value       = azurerm_public_ip.boundary_api_lb.id
}

output "vnet_id" {
  description = "ID of the virtual network"
  value       = module.vnet.vnet_id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = module.vnet.vnet_name
}

output "subnet_ids" {
  description = "IDs of the subnets"
  value       = module.vnet.vnet_subnets
}

output "nsg_id" {
  description = "ID of the network security group"
  value       = module.ingress-nsg.network_security_group_id
}

output "nsg_name" {
  description = "Name of the network security group"
  value       = module.ingress-nsg.network_security_group_name
}
# Bastion
output "bastion_public_ip" {
  description = "Public IP address of the Bastion host"
  value       = azurerm_public_ip.bastion.ip_address
}

output "bastion_public_ip_fqdn" {
  description = "FQDN of the Bastion host public IP"
  value       = azurerm_public_ip.bastion.fqdn
}

# Key Vault
output "keyvault_name" {
    description = "pre-requisite key vault name"
    value = azurerm_key_vault.vault.name
}

output "keyvault_id"{
    description = "pre-requisite key vault ID"
    value = azurerm_key_vault.vault.id
}

output "boundary_license_secret_id" {
  description = "Secret ID for Boundary license"
  value       = azurerm_key_vault_secret.boundary_license.versionless_id
}

output "boundary_tls_cert_secret_id" {
  description = "Secret ID for Boundary TLS certificate"
  value       = azurerm_key_vault_secret.boundary_tls_cert.versionless_id
}

output "boundary_tls_key_secret_id" {
  description = "Secret ID for Boundary TLS private key"
  value       = azurerm_key_vault_secret.boundary_tls_key.versionless_id
}

output "boundary_ca_bundle_secret_id" {
  description = "Secret ID for Boundary CA bundle"
  value       = azurerm_key_vault_secret.boundary_ca_bundle.versionless_id
}

output "boundary_database_password_key_vault_secret_name" {
  description = "Secret name for Boundary database password"
  value       = azurerm_key_vault_secret.boundary_db_password.name
}