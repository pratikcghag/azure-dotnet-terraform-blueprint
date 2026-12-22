# azure-dotnet-terraform-blueprint

[![Terraform Validate](https://github.com/pratikcghag/azure-dotnet-terraform-blueprint/actions/workflows/terraform-validate.yml/badge.svg)](https://github.com/pratikcghag/azure-dotnet-terraform-blueprint/actions/workflows/terraform-validate.yml)
[![Terraform >= 1.7](https://img.shields.io/badge/Terraform-%3E%3D1.7-7B42BC)](https://www.terraform.io/)
[![Azure](https://img.shields.io/badge/Cloud-Microsoft%20Azure-0078D4)](https://azure.microsoft.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-22c55e.svg)](LICENSE)

**A starting point for running a .NET 9 or Blazor app with Azure SQL**, as small Terraform modules: App Service with a staging slot, managed identity, Key Vault with RBAC, Application Insights, and GitHub Actions sign-in through OIDC.

---

## Architecture

```mermaid
flowchart TB
    GH["GitHub Actions\n(Entra ID OIDC · Zero Static Secrets)"] -->|terraform plan| RG

    subgraph RG["Azure Resource Group (rg-project-env)"]
        ASP["Linux App Service (.NET 9)\nHTTPS-Only · TLS 1.2 · /health"]
        SLOT["Staging Deployment Slot\n(Zero-Downtime Slot Swap)"]
        KV["Azure Key Vault\n(RBAC + Purge Protection)"]
        SQL[("Azure SQL Database\nTLS 1.2 · S2 / Basic")]
        AI["Application Insights\n+ Log Analytics Workspace"]

        ASP <--> SLOT
        ASP -->|Managed Identity · Key Vault Secrets User| KV
        ASP --> SQL
        ASP --> AI
    end
```

---

## Reusable Modules

| Module | Purpose |
| :--- | :--- |
| [`modules/app-service`](modules/app-service/main.tf) | Linux App Service Plan (.NET 9), HTTPS-only Web App, `SystemAssigned` Managed Identity, Key Vault RBAC assignment, and optional `staging` slot for zero-downtime swaps. |
| [`modules/sql-database`](modules/sql-database/main.tf) | Azure SQL Server (TLS 1.2) + Database with environment-specific SKUs (`Basic` for dev, `S2` for prod). |
| [`modules/key-vault`](modules/key-vault/main.tf) | RBAC-enabled Key Vault with 30-day soft-delete and purge protection. |
| [`modules/observability`](modules/observability/main.tf) | Log Analytics Workspace + Application Insights wired automatically into App Service telemetry. |

---

## Environments & Security

- **Dev (`environments/dev`)**: Cost-optimized (~$24/mo) using `B1` App Service + `Basic` Azure SQL.
- **Prod (`environments/prod`)**: Larger setup (~$206/mo) using `P1v3` with zero-downtime `staging` slot, `S2` Azure SQL, and 90-day log retention.
- See [Cost & Security Architecture](docs/cost-and-security.md) for the full breakdown and [OIDC Deploy Workflow](.github/workflows/deploy-oidc-example.yml) for secretless CI/CD.

- Costs are rough estimates for East US 2. Check the [Azure pricing calculator](https://azure.microsoft.com/pricing/calculator/) before you deploy.

### Before Production

This is a reference, and it keeps some things simple. You will want to add:

- **Remote state.** No backend is configured, so state stays on the machine that runs Terraform. That is also why the example workflow only plans and never applies.
- **Private networking.** Azure SQL accepts connections from any Azure service (`AllowAzureServices`). Use a private endpoint or VNet integration instead.
- **Entra ID sign-in for SQL.** The modules create a SQL admin with a password.

---

## Usage

```bash
cd environments/dev
terraform init
terraform plan -var="sql_admin_password=<strong-password>"
```

Every push runs `terraform fmt -check -recursive` and `terraform validate` across both `dev` and `prod` environments in GitHub Actions.

---

## Author

Built by **[Pratik C. Ghag](https://www.linkedin.com/in/pratik-ghag/)**, Technical Lead · Enterprise .NET, Blazor, SQL Server & Azure.
