# Lab evidence — 2026-12-20
This repository contains an independently implemented lab. It is not a claim of commercial production experience.
Do not commit tokens, subscription/tenant IDs, user object IDs, account names, real client data, state files, or sensitive screenshots.

| Test | Date | Expected behavior | Actual result | Redacted artifact |
|---|---|---|---|---|
| Terraform validate | 2026-12-20 | Pass | PASS in Azure Cloud Shell | Private terminal log |
| Terraform mock tests | 2026-12-20 | Pass | PASS — 2 passed, 0 failed | Private terminal log |
| Terraform bootstrap plan | 2026-12-20 | Reviewed, only lab resources | PASS — exit 0, 10 add, 0 change, 0 destroy; saved and resource inventory reviewed | Private devops-bootstrap-plan.log |
| Bootstrap apply | 2026-12-20 | Successful | PASS — 10 added, 0 changed, 0 destroyed, exit 0 | Private devops-bootstrap-apply.log |
| Registry security configuration | 2026-12-20 | Basic ACR, admin disabled, managed identity auth supported | PASS — Basic; Succeeded; admin false; ARM token authentication enabled; registry RBAC mode LegacyRegistryPermissions | Private devops-bootstrap-verification.log |
| GitHub deployment environment | 2026-12-20 | Scope to `azure-lab`, main branch only | PASS — 1 branch, 0 tags; 3 encrypted identity identifiers and 3 scoped app variables configured | GitHub Settings > Environments |
| Initial image build | 2026-12-20 | Build known-good bootstrap | FAIL — Unable to find Dockerfile (exit 1); corrected working directory and build succeeded, registry push pending | Private devops-acr-bootstrap-build.log and retry log |
| Container App deployment | | Successful | PENDING | |
| Security checks | | As documented | Pending | |
| Failure/recovery test | | As documented | Pending | |
| Cleanup | | Lab resources removed | Pending | |

Add sanitized screenshots and short commands, record problems honestly, and include your troubleshooting decisions.

## Bootstrap review (2026-12-20)

The authenticated Terraform bootstrap plan used the isolated lab resource group, not the production website or its Vercel deployment. The reviewed 10 planned creations are the resource group, Container Apps environment, Basic ACR, Log Analytics workspace, two user-assigned managed identities, one GitHub OIDC federated identity credential, and three scoped ACR roles (Reader, AcrPush, AcrPull). `deploy_app=false`: the Container App will be created only after the demo image is successfully built and pushed. State and the saved plan are retained privately in Cloud Shell. Budget target: USD $40/month shared across the labs. Basic ACR plus a scale-to-zero consumption app and capped log ingestion are selected; actual monthly costs have not been verified. Bootstrap provisioning succeeded: ten resources created, no changes or deletions; Container Apps environment completed in 1m46s. This does not yet prove the app runs.

## Incident 01: ACR build context path (2026-12-20)

The ACR build initially exited 1 with `ERROR: Unable to find 'Dockerfile'.` The app files had been copied to a temporary directory to exclude Terraform state, private logs and Git history, but the CLI was invoked from the parent working directory with `-f Dockerfile` and a different context path. Verified `Dockerfile` existed in the temporary context, changed working directory into the context and ran `az acr build --registry <lab-registry> --image demo:bootstrap --build-arg APP_VERSION=bootstrap -f Dockerfile .`. The corrected build executed all 11 Dockerfile stages and tagged `demo:bootstrap`; push completion was pending when observed. No secrets or state were included in the image context. This demonstrates the distinction between cloud resource provisioning and container build tooling failures.
