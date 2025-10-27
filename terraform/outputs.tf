output "website_url" {
  value = azurerm_storage_account.portfolio_storage.primary_web_endpoint
  description = "Static website URL"
}

output "container_url" {
  value = "http://${azurerm_container_group.portfolio_container.fqdn}"
  description = "Container instance URL"
}

output "acr_login_server" {
  value = azurerm_container_registry.acr.login_server
  description = "Container registry URL"
}
