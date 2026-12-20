mock_provider "azurerm" {}

variables {
  subscription_id  = "00000000-0000-0000-0000-000000000010"
  tenant_id        = "00000000-0000-0000-0000-000000000011"
  suffix           = "mock123"
  confirm_lab_only = true

  github_repository = "example-owner/example-repo"
}
run "bootstrap_plan" {
  command = plan
  assert {
    condition     = length(azurerm_container_app.lab) == 0 && length(azurerm_role_assignment.github_deploy) == 0
    error_message = "Do not deploy an app until a baseline image exists."
  }
  assert {
    condition     = !azurerm_container_registry.lab.admin_enabled && azurerm_role_assignment.runtime_pull.role_definition_name == "AcrPull"
    error_message = "The runtime should pull using managed identity and not registry passwords."
  }
  assert {
    condition     = azurerm_federated_identity_credential.github.subject == "repo:example-owner/example-repo:environment:azure-lab"
    error_message = "Federation must match the protected GitHub environment."
  }
}
run "application_plan" {
  command = plan
  variables {
    deploy_app = true
  }
  assert {
    condition     = azurerm_container_app.lab[0].revision_mode == "Single" && !azurerm_container_app.lab[0].ingress[0].allow_insecure_connections
    error_message = "Only one active revision and HTTPS ingress for this lab."
  }
  assert {
    condition     = azurerm_container_app.lab[0].template[0].min_replicas == 0
    error_message = "Consumption app should scale to zero."
  }
}

run "immutable_oidc_subject" {
  command = plan
  variables {
    github_repository = "example-owner@123456/example-repo@987654"
    deploy_app        = true
  }
  assert {
    condition     = azurerm_federated_identity_credential.github.subject == "repo:example-owner@123456/example-repo@987654:environment:azure-lab"
    error_message = "An immutable subject must preserve both numeric IDs and the exact environment."
  }
  assert {
    condition     = azurerm_container_app.lab[0].workload_profile_name == "Consumption"
    error_message = "The lab must retain the Consumption workload profile."
  }
}
