terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }
}

data "azurerm_client_config" "current" {}

variable "project_name" {
  type    = string
  default = "enterpriseapp"
}

variable "location" {
  type    = string
  default = "eastus2"
}

variable "sql_admin_login" {
  type    = string
  default = "sqladmin"
}

variable "sql_admin_password" {
  type      = string
  sensitive = true
}

locals {
  name_prefix = "${var.project_name}-prod"
  tags = {
    project     = var.project_name
    environment = "prod"
    managed_by  = "terraform"
  }
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name_prefix}"
  location = var.location
  tags     = local.tags
}

module "observability" {
  source              = "../../modules/observability"
  name_prefix         = local.name_prefix
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  retention_in_days   = 90
  tags                = local.tags
}

module "key_vault" {
  source              = "../../modules/key-vault"
  name_prefix         = local.name_prefix
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  tags                = local.tags
}

module "sql_database" {
  source              = "../../modules/sql-database"
  name_prefix         = local.name_prefix
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  sku_name            = "S2"
  max_size_gb         = 50
  admin_login         = var.sql_admin_login
  admin_password      = var.sql_admin_password
  tags                = local.tags
}

module "app_service" {
  source                         = "../../modules/app-service"
  name_prefix                    = local.name_prefix
  location                       = azurerm_resource_group.this.location
  resource_group_name            = azurerm_resource_group.this.name
  sku_name                       = "P1v3"
  enable_staging_slot            = true
  app_insights_connection_string = module.observability.app_insights_connection_string
  key_vault_id                   = module.key_vault.key_vault_id
  tags                           = local.tags
}

output "web_app_url" {
  value = module.app_service.web_app_url
}

output "staging_slot_url" {
  value = module.app_service.staging_slot_url
}

output "key_vault_uri" {
  value = module.key_vault.key_vault_uri
}
