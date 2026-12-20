locals {
  name = "azdevops-${var.suffix}"
  tags = {
    project     = "azure-devops-automated-deployment"
    environment = "lab"
    managed_by  = "terraform"
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "lab" {
  name                = "law-${local.name}"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.1
  tags                = local.tags
}

resource "azurerm_container_registry" "lab" {
  name                = "acrdevops${var.suffix}"
  resource_group_name = azurerm_resource_group.lab.name
  location            = var.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags
}

resource "azurerm_container_app_environment" "lab" {
  name                       = "cae-${local.name}"
  resource_group_name        = azurerm_resource_group.lab.name
  location                   = var.location
  log_analytics_workspace_id = azurerm_log_analytics_workspace.lab.id
  tags                       = local.tags

  # Azure provisions this default profile; declare it to avoid plan drift.
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_user_assigned_identity" "runtime" {
  name                = "id-runtime-${var.suffix}"
  resource_group_name = azurerm_resource_group.lab.name
  location            = var.location
  tags                = local.tags
}

resource "azurerm_user_assigned_identity" "github" {
  name                = "id-github-${var.suffix}"
  resource_group_name = azurerm_resource_group.lab.name
  location            = var.location
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "github" {
  name      = "github-environment"
  parent_id = azurerm_user_assigned_identity.github.id
  audience  = ["api://AzureADTokenExchange"]
  issuer    = "https://token.actions.githubusercontent.com"
  subject   = "repo:${var.github_repository}:environment:azure-lab"
}

resource "azurerm_role_assignment" "runtime_pull" {
  scope                = azurerm_container_registry.lab.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.runtime.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "github_push" {
  scope                = azurerm_container_registry.lab.id
  role_definition_name = "AcrPush"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "github_acr_read" {
  scope                = azurerm_container_registry.lab.id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_container_app" "lab" {
  count                        = var.deploy_app ? 1 : 0
  name                         = "app-${local.name}"
  resource_group_name          = azurerm_resource_group.lab.name
  container_app_environment_id = azurerm_container_app_environment.lab.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = local.tags
  depends_on                   = [azurerm_role_assignment.runtime_pull]

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.runtime.id]
  }

  registry {
    server   = azurerm_container_registry.lab.login_server
    identity = azurerm_user_assigned_identity.runtime.id
  }

  ingress {
    external_enabled           = true
    target_port                = 8080
    allow_insecure_connections = false
    transport                  = "auto"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = 0
    max_replicas = 2
    container {
      name   = "web"
      image  = "${azurerm_container_registry.lab.login_server}/demo:${var.initial_image_tag}"
      cpu    = 0.25
      memory = "0.5Gi"

      readiness_probe {
        transport = "HTTP"
        port      = 8080
        path      = "/api/healthz"
      }
      liveness_probe {
        transport = "HTTP"
        port      = 8080
        path      = "/api/healthz"
      }
    }
  }

  lifecycle {
    # The release workflow owns image revisions; infrastructure stays declarative.
    ignore_changes = [template[0].container[0].image]
  }
}

resource "azurerm_role_assignment" "github_deploy" {
  count                = var.deploy_app ? 1 : 0
  scope                = azurerm_container_app.lab[0].id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}
