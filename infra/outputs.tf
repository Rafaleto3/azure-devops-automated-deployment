output "resource_group" {
  value = azurerm_resource_group.lab.name
}
output "acr_name" {
  value = azurerm_container_registry.lab.name
}
output "github_client_id" {
  value = azurerm_user_assigned_identity.github.client_id
}
output "app_name" {
  value = var.deploy_app ? azurerm_container_app.lab[0].name : null
}
output "app_url" {
  value = var.deploy_app ? "https://${azurerm_container_app.lab[0].ingress[0].fqdn}" : null
}
