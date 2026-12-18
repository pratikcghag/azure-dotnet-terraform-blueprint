# Cost & Security Architecture

## Estimated Monthly Azure Cost (East US 2)

| Resource | Dev (`environments/dev`) | Prod (`environments/prod`) |
| :--- | :--- | :--- |
| **App Service Plan (Linux .NET 9)** | `B1` (~$13/mo) | `P1v3` with `staging` slot (~$110/mo) |
| **Azure SQL Database** | `Basic` 2 GB (~$5/mo) | `S2` 50 GB (~$75/mo) |
| **Azure Key Vault (RBAC)** | Standard (~$1/mo) | Standard (~$1/mo) |
| **Log Analytics + App Insights** | 30-day retention (~$5/mo) | 90-day retention (~$20/mo) |
| **Estimated Total** | **~$24 / month** | **~$206 / month** |

## Security Defaults Enforced by Terraform
- **HTTPS-only & TLS 1.2 minimum** enforced on both App Service and Azure SQL Server.
- **FTPS disabled** (`ftps_state = "Disabled"`).
- **Zero long-lived cloud secrets in CI**: Reference GitHub Actions workflow uses **Entra ID OIDC Federated Credentials** (`id-token: write`).
- **Managed Identity + Key Vault RBAC**: App Service uses a `SystemAssigned` identity granted least-privilege `Key Vault Secrets User` (no legacy Access Policies, no hardcoded connection strings in source).
- **Soft-delete & Purge Protection** enabled on Key Vault to prevent accidental secret destruction.
