# Common deployment workflow

Use Azure CLI and Terraform locally (Bash via WSL/Git Bash on Windows). Do not run against a client or production tenant.
Resource provider auto-registration is disabled to avoid unreviewed subscription-level changes. Ask the authorized lab subscription admin to check required namespaces and register only those needed: Microsoft.Compute, Microsoft.Network, Microsoft.Storage, Microsoft.KeyVault, Microsoft.OperationalInsights, Microsoft.Insights and Microsoft.ManagedIdentity for infrastructure; Microsoft.App, Microsoft.ContainerRegistry, Microsoft.OperationalInsights and Microsoft.ManagedIdentity for DevOps; Microsoft.ManagedIdentity, Microsoft.OperationalInsights, Microsoft.Insights and optional Microsoft.AADIAM for identity logging.

Use a disposable subscription, confirm cost estimates in the Azure Pricing Calculator and set a resource-group cost budget/alert in Cost Management.
Budget alerts are not spending limits. Provision only one lab at a time, destroy resources after collecting evidence.

```bash
az login --tenant <LAB_TENANT_ID>
az account set --subscription <LAB_SUBSCRIPTION_ID>
az account show --query '{subscription:id,tenant:tenantId,name:name}'
cd infra
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars: use actual IDs and a unique suffix. Read the project README first;
# set confirm_lab_only=true only once you have reviewed the scope.
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=lab.tfplan
terraform show lab.tfplan
# Manually inspect all resource changes. Apply ONLY when approved and budgeted.
terraform apply lab.tfplan
terraform output
```

Keep terraform.tfvars, plans and state locally in a restricted directory. Provider state may contain sensitive attributes even if no password or secret is manually supplied.
For team environments, configure an independently secured Azure Blob backend with state locking, Entra authentication, restricted network access and versioning. Do not commit backend credentials.
Preserve the generated .terraform.lock.hcl in Git after validating.
Cleanup:
```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```
Review Resource Groups and Cost Management afterward. Do not delete resources manually unless the plan cannot clean up and you have confirmed ownership. Costs and soft-deleted resources can remain; see project limitations.

Offline security assertions are supplied under infra/tests. Once provider initialization and validation work, use terraform test from infra to run the mock plans; they never need Azure credentials or deploy resources. Mock assertions are not a replacement for a live reviewed plan.
