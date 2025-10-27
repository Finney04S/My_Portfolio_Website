terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
  
  backend "azurerm" {
    resource_group_name  = "tfstate-rg"
    storage_account_name = "tfstatestorage"
    container_name       = "tfstate"
    key                  = "portfolio.terraform.tfstate"
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

# Resource Group
resource "azurerm_resource_group" "portfolio_rg" {
  name     = "${var.project_name}-${var.environment}-rg"
  location = var.location
  
  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Storage Account for Static Website
resource "azurerm_storage_account" "portfolio_storage" {
  name                     = "${var.project_name}${var.environment}sa"
  resource_group_name      = azurerm_resource_group.portfolio_rg.name
  location                 = azurerm_resource_group.portfolio_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  
  static_website {
    index_document     = "index.html"
    error_404_document = "404.html"
  }
  
  tags = {
    Environment = var.environment
  }
}

# Upload website files to blob storage
resource "azurerm_storage_blob" "index_html" {
  name                   = "index.html"
  storage_account_name   = azurerm_storage_account.portfolio_storage.name
  storage_container_name = "$web"
  type                   = "Block"
  source                 = "../index.html"
  content_type           = "text/html"
}

# Container Registry (for Docker images)
resource "azurerm_container_registry" "acr" {
  name                = "${var.project_name}${var.environment}acr"
  resource_group_name = azurerm_resource_group.portfolio_rg.name
  location            = azurerm_resource_group.portfolio_rg.location
  sku                 = "Basic"
  admin_enabled       = true
}

# Azure Container Instance (to run Docker container)
resource "azurerm_container_group" "portfolio_container" {
  name                = "${var.project_name}-${var.environment}-aci"
  location            = azurerm_resource_group.portfolio_rg.location
  resource_group_name = azurerm_resource_group.portfolio_rg.name
  os_type             = "Linux"
  dns_name_label      = "${var.project_name}-${var.environment}"
  
  container {
    name   = "portfolio"
    image  = "${azurerm_container_registry.acr.login_server}/portfolio:latest"
    cpu    = "0.5"
    memory = "1.0"
    
    ports {
      port     = 80
      protocol = "TCP"
    }
  }
  
  image_registry_credential {
    server   = azurerm_container_registry.acr.login_server
    username = azurerm_container_registry.acr.admin_username
    password = azurerm_container_registry.acr.admin_password
  }
  
  tags = {
    Environment = var.environment
  }
}
