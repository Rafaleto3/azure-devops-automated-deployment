# Lab evidence — 2026-12-20
This repository contains an independently implemented lab. It is not a claim of commercial production experience.
Do not commit tokens, subscription/tenant IDs, user object IDs, account names, real client data, state files, or sensitive screenshots.

| Test | Date | Expected behavior | Actual result | Redacted artifact |
|---|---|---|---|---|
| Terraform validate | 2026-12-20 | Pass | PASS in Azure Cloud Shell | Private terminal log |
| Terraform mock tests | 2026-12-20 | Pass | PASS — 2 passed, 0 failed | Private terminal log |
| Terraform bootstrap plan | 2026-12-20 | Reviewed, only lab resources | PASS — exit 0, 10 add, 0 change, 0 destroy; saved and resource inventory reviewed | Private devops-bootstrap-plan.log |
| Deployment | | Successful | NOT YET APPLIED | |
| Security checks | | As documented | Pending | |
| Failure/recovery test | | As documented | Pending | |
| Cleanup | | Lab resources removed | Pending | |

Add sanitized screenshots and short commands, record problems honestly, and include your troubleshooting decisions.

## Bootstrap review (2026-12-20)

The authenticated Terraform bootstrap plan used the isolated lab resource group, not the production website or its Vercel deployment. The reviewed 10 planned creations are the resource group, Container Apps environment, Basic ACR, Log Analytics workspace, two user-assigned managed identities, one GitHub OIDC federated identity credential, and three scoped ACR roles (Reader, AcrPush, AcrPull). `deploy_app=false`: the Container App will be created only after the demo image is successfully built and pushed. State and the saved plan are retained privately in Cloud Shell. Verify the incremental cost against the $40/month portfolio target before applying; scale the demo to zero when idle. No live DevOps resources have been provisioned yet.
