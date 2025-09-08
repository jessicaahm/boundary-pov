
data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "vault" {
  name                       = "prereqvault"
  location                   = var.location
  resource_group_name        = var.resource_group_name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "premium"
  soft_delete_retention_days = 7

  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    key_permissions = [
      "Get",
      "List",
      "Create",
      "Delete",
      "Update",
      "Import",
      "Backup",
      "Restore",
      "Recover",
      "Purge"
    ]

    secret_permissions = [
      "Get",
      "List",
      "Set",
      "Delete",
      "Backup",
      "Restore",
      "Recover",
      "Purge"
    ]

    certificate_permissions = [
      "Get",
      "List",
      "Create",
      "Delete",
      "Update",
      "Import",
      "Backup",
      "Restore",
      "Recover",
      "Purge"
    ]
  }
}

# Create the pre-requisite Key# Key Vault Secret - Boundary License
resource "azurerm_key_vault_secret" "boundary_license" {
  name         = "boundary-license"
  value        = file("${path.root}/license/boundary.hclic")
  key_vault_id = azurerm_key_vault.vault.id
}

# Key Vault Secret - Database Password
resource "azurerm_key_vault_secret" "boundary_db_password" {
  name         = "boundary-db-password"
  value        = "BoundaryDBPassword123!"  # Use a secure password
  key_vault_id = azurerm_key_vault.vault.id
}

# TLS Certificate Secrets - Using actual certificate files
resource "azurerm_key_vault_secret" "boundary_tls_cert" {
  name         = "boundary-tls-cert"
  value        = base64encode(file("${path.root}/cert/certs/boundary.crt"))
  key_vault_id = azurerm_key_vault.vault.id
}

resource "azurerm_key_vault_secret" "boundary_tls_key" {
  name         = "boundary-tls-key"
  value        = base64encode(file("${path.root}/cert/certs/boundary.key"))
  key_vault_id = azurerm_key_vault.vault.id
}

resource "azurerm_key_vault_secret" "boundary_ca_bundle" {
  name         = "boundary-ca-bundle"
  value        = base64encode(file("${path.root}/cert/certs/ca-bundle.crt"))
  key_vault_id = azurerm_key_vault.vault.id
}
