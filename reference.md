
- Pre-requisite (Set up infra)
   - [Azure Compute] https://learn.microsoft.com/en-us/azure/virtual-machines/linux/quick-create-terraform?tabs=azure-cli

- USE CASE 1 [Self-Managed Workers - HCP]: 
   - https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-workers
   - Worker Types - https://developer.hashicorp.com/hcp/docs/boundary/self-managed-workers
   - Self-Managed Workers Operations: https://developer.hashicorp.com/hcp/docs/boundary/self-managed-workers
- USE CASE 2 [INTGERATE WITH AZURE ENTRA_ID]:
   - https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-azure
   - Connect to SSH - https://developer.hashicorp.com/boundary/tutorials/get-started-community/community-get-started-connect

- USE CASE 3 [OIDC-IDP-GROUP]: https://developer.hashicorp.com/boundary/tutorials/identity-management/oidc-idp-groups
- USE CASE 4 [Multi-Hop]: https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-multi-hop - done
- USE CASE 5 [Integration with Vault]: https://developer.hashicorp.com/boundary/tutorials/credential-management/hcp-vault-cred-brokering-quickstart#credential-stores
- USE CASE 6 [Session Management]: https://developer.hashicorp.com/boundary/tutorials/hcp-administration/hcp-manage-sessions
- USE CASE 8: Host Discovery (Azure):
   - https://developer.hashicorp.com/boundary/docs/concepts/host-discovery/azure
   - Troubleshoot - https://developer.hashicorp.com/boundary/tutorials/host-management/azure-host-catalogs
- General:
   - Boundary Reference Architecture: https://github.com/hashicorp/boundary-reference-architecture
   - Credential Injection vs Brokering: https://developer.hashicorp.com/boundary/docs/concepts/credential-management
   - Credential Brokering to MSSQL in Azure using SSMS: https://support.hashicorp.com/hc/en-us/articles/24225481094931-HCP-Boundary-Vault-Credential-Brokering-for-MSSQL-Server-Connection-in-Azure-via-SSMS-Azure-Data-Studio
   - Setup MSSQL Server (On-Prem): https://hub.docker.com/r/microsoft/mssql-server
   - Install Docker Desktop: https://hub.docker.com/r/microsoft/mssql-server
   - NSG and how it work: https://learn.microsoft.com/en-us/azure/virtual-network/network-security-group-how-it-works