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
| Initial image build | 2026-12-20 | Build known-good bootstrap | FAIL — Unable to find Dockerfile (exit 1); corrected working directory, build and push succeeded (exit 0) | Private devops-acr-bootstrap-build.log and retry log |
| Container App deployment | 2026-12-20 | Successful | PASS — 2 added, 0 changed, 0 destroyed, exit 0 | Private devops-app-apply.log |
| Live HTTPS health and version | 2026-12-20 | HTTP 200, status ok and version bootstrap | PASS — both HTTP 200; root rendered in browser with status ok, platform container, release bootstrap | Private devops-bootstrap-smoke.log |
| Live Azure Monitor request metric | 2026-12-20 | Non-zero HTTP request metrics | PASS — 7 requests in 12:50 UTC one-minute interval; provisioning Succeeded, latest ready revision present, insecure ingress false, maximum replicas 2 | Private devops-monitor-metrics.log |
| First automated CD | 2026-12-20 | Successful OIDC exchange and deployment | FAIL — AADSTS700213, exact federated subject mismatch; app unchanged | [Deploy run 1](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50627321105) |
| Second automated CD | 2026-12-20 | OIDC, build/push, digest-based deployment, live health and version | PASS — 2m49s, HTTP 200 on both endpoints, new version and digest verified independently | [Deploy run 2](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629301990), private devops-automated-release-smoke.log |
| Manually dispatched automated rollback | 2026-12-20 | Restore bootstrap digest and healthy version | PASS — 1m42s, HTTP 200, original digest restored | [Rollback run 1](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629744787) |
| Log Analytics query | 2026-12-20 | Retrieve app log records | BLOCKED — CLI extension prompt and REST query timed out; ingestion not verified | Private query logs |
| Final Terraform drift check | 2026-12-20 | Successful refreshed plan | BLOCKED — Cloud Shell Graph token acquisition timed out, exit 1; no changes applied | Private devops-final-drift-check.log |
| Cleanup / retention | 2026-12-20 | Keep small authorized demo running | Retained intentionally; no cleanup applied | Azure lab resource group |

Evidence consists of actual pipeline run history, independent Azure and HTTP observations, sanitized command output and private terminal logs. It is not a continuous screen recording.

## Bootstrap review (2026-12-20)

The authenticated Terraform bootstrap plan used the isolated lab resource group, not the production website or its Vercel deployment. The reviewed 10 planned creations are the resource group, Container Apps environment, Basic ACR, Log Analytics workspace, two user-assigned managed identities, one GitHub OIDC federated identity credential, and three scoped ACR roles (Reader, AcrPush, AcrPull). `deploy_app=false`: the Container App will be created only after the demo image is successfully built and pushed. State and the saved plan are retained privately in Cloud Shell. Budget target: USD $40/month shared across the labs. Basic ACR plus a scale-to-zero consumption app and capped log ingestion are selected; actual monthly costs have not been verified. Bootstrap provisioning succeeded: ten resources created, no changes or deletions; Container Apps environment completed in 1m46s. The app was deployed and independently tested in the subsequent phase below.

## Incident 01: ACR build context path (2026-12-20)

The ACR build initially exited 1 with `ERROR: Unable to find 'Dockerfile'.` The app files had been copied to a temporary directory to exclude Terraform state, private logs and Git history, but the CLI was invoked from the parent working directory with `-f Dockerfile` and a different context path. Verified `Dockerfile` existed in the temporary context, changed working directory into the context and ran `az acr build --registry <lab-registry> --image demo:bootstrap --build-arg APP_VERSION=bootstrap -f Dockerfile .`. The corrected build executed all 11 Dockerfile stages and tagged `demo:bootstrap`; push completed successfully (ACR task `ca1`, 39s, exit 0). The recorded manifest digest was `sha256:f974fc620f4af61c089db6377a783817b06002202e26f75a3e212f57cc96e2b4`. No secrets or state were included in the image context. This demonstrates the distinction between cloud resource provisioning and container build tooling failures.


## Incident 02: Cloud Shell data-plane authentication

The separate `az acr repository show` check timed out while obtaining an AAD token for the registry data plane and fell back to a username prompt. Admin authentication was disabled as designed; the prompt was cancelled, rather than enabling registry admin credentials or sharing a password. The successful ACR task push and digest provide evidence of publication; the actual runtime image pull is a separate acceptance test. This is not evidence that the image push failed.

## Incident 03: Azure-managed default workload profile

The first application plan showed **2 add, 1 change, 0 destroy**, with an unexpected removal of the cloud-populated Consumption workload profile. Stopped before applying. Explicitly declared the default Consumption profile in Terraform, without dedicated node counts, in [commit c76ce4b](https://github.com/Rafaleto3/azure-devops-automated-deployment/commit/c76ce4bd687b4445764c0da1d5fe8ab115f58349). Validated the revised configuration in Cloud Shell and regenerated a plan: **2 add, 0 change, 0 destroy**. A JSON allowlist checked exactly the intended Container App and app-scoped Contributor assignment before apply. The profile correction also passed [Terraform CI](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50626907600). Review before apply; never apply a plan with unintended drift simply because it has no deletes.

## CI verification

- [Application CI run 7](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50626446441): succeeded (30 seconds).
- [Terraform static validation run 7](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50626446458): succeeded (17 seconds).
- Manual CD and rollback are separate acceptance tests; both ultimately succeeded (see detailed observations below).

## Interview walkthrough — explain what was done

1. **Problem and architecture:** Demonstrate moving a portable Node.js application to Azure Container Apps without modifying any production website. ACR stores immutable image digests. The runtime uses a separate user-assigned identity with AcrPull; GitHub Actions uses environment-bound OIDC federation, ACR-scoped AcrPush/Reader and app-scoped Contributor rather than a long-lived client secret.
2. **Infrastructure as code:** Bootstrap the registry, identities, monitoring and environment before the image exists. Review a saved Terraform plan; build and push the known-good bootstrap image, then plan/apply the app and its deployment role. Terraform manages the infrastructure; the release workflow manages only container image revisions.
3. **Troubleshooting:** A build-context path mismatch caused the first ACR build failure; correct the working directory and verify the push/digest. A token audience timeout prevented a separate Cloud Shell registry query; keep admin authentication disabled. An Azure-generated default profile appeared as drift; declare the existing Consumption profile explicitly and regenerate the plan, checking for no unintended modifications.
4. **Acceptance criteria:** Verify HTTPS, the home page, health and version endpoints; establish a known-good release. Trigger CD by manual dispatch from main, inspect job logs, verify the expected version from the actual endpoint, and test rollback to the trusted bootstrap digest. Do not claim a successful step before observations are recorded.
5. **Cost and production tradeoffs:** Basic ACR, min replicas 0, max 2, 0.25 vCPU and 0.5 GiB memory, capped log ingestion. This is a portfolio lab rather than a production SLA. Production would need budget alerts, stronger environment approval, private networking where justified, vulnerability scanning, traffic/availability design, and reliable monitoring alerts. Azure costs are not guaranteed by a Terraform plan.

## Azure application deployment — verified

After the reviewed revised plan, Terraform created the Container App (20s) and its app-scoped GitHub role (31s). Final output: **2 added, 0 changed, 0 destroyed; exit 0**. Combined with the bootstrap phase, 12 creations (including RBAC and federation objects) were applied. The app successfully pulled and served the private registry image using the runtime identity, without enabling ACR admin credentials.

**Live demo:** [Cloud Migration Demo](https://app-azdevops-rr261220.happyfield-046f14c6.eastus.azurecontainerapps.io/)

Observed in a freshly opened browser: service health **ok**, platform **container**, release **bootstrap**. Direct HTTPS smoke tests returned:

```text
GET /api/healthz
{"status":"ok"}
HTTP 200
GET /api/version
{"version":"bootstrap","platform":"container"}
HTTP 200
```

The first manual GitHub release [run 1](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50627321105) was requested from main after verification of the known-good baseline. Its conclusion must be checked separately.

## Incident 04: immutable GitHub OIDC subject mismatch

[Deploy run 1](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50627321105) failed at `azure/login@v2` with AADSTS700213 (no matching federated identity record); npm tests succeeded first. The actual subject included immutable owner and repo numeric IDs, whereas we initially configured the legacy name-only subject. No image was published or app revision changed by that run. [GitHub documentation](https://docs.github.com/en/actions/reference/security/oidc) explains that repositories created after July 15, 2026 use immutable default subject claims.

- Legacy format: `repo:OWNER/REPO:environment:azure-lab`
- Immutable format: `repo:OWNER@OWNER-ID/REPO@REPO-ID:environment:azure-lab`

Updated validation in [commit f28030b](https://github.com/Rafaleto3/azure-devops-automated-deployment/commit/f28030beffbb8f2a9c9dfb37f0f5dead3923602f) to accept either exact repository component, never a wildcard. In the live environment, use the exact presented subject without broadening the scope or issuing a client secret. Retry after applying and allowing federation propagation; the live bootstrap demo is responsive independently of this failure.

## Monitoring verification

The Azure Resource Manager response indicated `Succeeded`, a populated latest-ready revision, ingress external (intended public demo), `allowInsecure: false`, and max replicas 2. Terraform declares minimum replicas 0; the API returned null for minReplicas. Azure Monitor `Requests` Total recorded **7** in the one-minute interval beginning **2026-12-20T12:50:00Z**. This is live Azure Monitor telemetry, not yet proof of Log Analytics custom table ingestion or alert delivery.

### Federation repair result

The first repair plan also showed a possible removal of the app's default Consumption profile. Declared the app's `workload_profile_name = "Consumption"` in [commit 104c5eb](https://github.com/Rafaleto3/azure-devops-automated-deployment/commit/104c5eb8a41b3c2d1216ccf8ffd450d5b564b5e3) and re-planned. The revised plan contained exactly one in-place federated credential subject update. Terraform apply succeeded in 2 seconds: **0 added, 1 changed, 0 destroyed; exit 0**. Verified via a second manual [Deploy run 2](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629301990): npm tests and the azure/login step both passed. The run subsequently completed successfully; see the next section for independent acceptance evidence.

## Successful continuous deployment — run 2

[Run 2](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629301990) completed successfully in **2m49s**: application tests, OIDC exchange, authenticated ACR push, digest resolution, Container App image update, and release smoke verification. Independent check at **2026-12-20 13:12:49 UTC**:

```text
GET /api/healthz -> {"status":"ok"} HTTP 200
GET /api/version -> {"version":"104c5eb8a41b3c2d1216ccf8ffd450d5b564b5e3-50629301990-1","platform":"container"} HTTP 200
ARM provisioning state: Succeeded
Latest ready revision suffix: 0000001
Image digest: sha256:7132153525e7a9354b0e25486d4fa12357944bb4d07b80d8a66ab92942e59768
```

Browser refresh independently showed the exact new release label and healthy state. This proves the app changed from the bootstrap tag to the new pipeline-produced image by digest, using secretless authentication. A trusted rollback to `bootstrap` was dispatched as [rollback run 1](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629744787); the run subsequently succeeded (see below).

Added an immutable-subject and Consumption-profile regression test in [commit 6d699c7](https://github.com/Rafaleto3/azure-devops-automated-deployment/commit/6d699c739d780ffb3dbe7f269e7130522b274c33). [Terraform static validation run](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629548231) passed. Cloud Shell Log Analytics custom-table query initially stopped on a CLI extension installation prompt (timeout exit 124); this does not invalidate the independently verified Azure Monitor Requests metric and does not prove custom log ingestion.


## Successful rollback — run 1

[Rollback run 1](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50629744787) completed successfully in **1m42s**. It resolved the trusted bootstrap tag to its digest, updated the app to that immutable image and verified the health and version. Independent Cloud Shell evidence at **2026-12-20 13:15:58 UTC**:

```text
GET /api/healthz -> {"status":"ok"} HTTP 200
GET /api/version -> {"version":"bootstrap","platform":"container"} HTTP 200
ARM provisioning state: Succeeded
Latest ready revision suffix: 0000002
Image digest: sha256:f974fc620f4af61c089db6377a783817b06002202e26f75a3e212f57cc96e2b4
```

The digest matches the recorded original successful ACR build. The public demo also rendered bootstrap and healthy status in the browser. This is a **manually triggered automated rollback** to a known-good release, not a live test of the deployment workflow's automatic rollback-on-failure branch. The public demo is deliberately left at the restored bootstrap version.

## Remaining verification and cost controls

- Log Analytics: a direct query using the documented REST endpoint also timed out (exit 124); no claim of ingestion, KQL results or alert delivery. Azure Monitor live Requests metric is independently confirmed. No additional permission or credential changes were made for this query.
- Final drift check: attempted `terraform plan -input=false -no-color -detailed-exitcode` after successful rollback. Cloud Shell could not acquire a Microsoft Graph token (portal token timeout, exit 1). No plan was successfully generated and no further apply was attempted. Reauthenticate in the lab context before refreshing the plan. Do not confuse a blocked refreshed plan with confirmed infrastructure drift or with app failure. Live endpoint and resource provisioning checks had already succeeded independently.
- Vercel: portable Vercel-compatible source is provided; no fresh Vercel preview deployment or platform parity test was performed, and no live Corvynt website, domain or DNS was modified. Azure deployment is proven, but this is not evidence of a completed migration from a live Vercel service.
- Actual CI/CD ran on GitHub Actions; Azure Pipelines YAML is an alternative example, not a tested Azure DevOps Services pipeline.
- ACR Basic and the public Consumption demo remain running under the agreed shared lab cost target; scale-to-zero configuration and a 0.1 GB/day log cap reduce exposure, but are not spending caps. Review Cost Management actuals/budgets before adding more workloads. Private state and detailed logs are retained only in the authenticated Cloud Shell workspace.

### Interview practice: evidence-based explanation

Explain the difference between the control plane (Terraform declares infrastructure; ARM provides provisioning state), data plane (ACR stores images, the runtime pulls them), and release pipeline (GitHub Actions tests, authenticates with OIDC, pushes and deploys an image digest). Show the failed OIDC run alongside the repaired successful run. Explain why exact federated subjects, separate identities, narrow scoped roles, health/version tests and a trusted rollback image matter. Demonstrate the live demo and both revisions' captured version/digest evidence. Discuss the unresolved log-query and refreshed-plan authentication limitations honestly; distinguish verified features from planned enhancements. This is a guided portfolio lab, not a commercial production engagement.
