# Live Azure lab deployment journal

**Date:** 2026-12-20  
**Scope:** Authorized personal portfolio lab; not a customer or production workload.  
**Evidence status:** Azure infrastructure and application, CI/CD release and rollback verified. This journal preserves the early CI incident; see [current complete test evidence](EVIDENCE.md) and [recruiter demonstration](DEMONSTRATION.md) for later live observations.

## Shared preparation

- The Azure subscription was verified as enabled. A dedicated Standard LRS Azure Files share was provisioned and verified mounted in Cloud Shell to preserve Terraform state between sessions.
- Cloned all three public project repositories into Cloud Shell; executed `terraform init`, `terraform validate`, and `terraform test` for each. Raw logs and Terraform plan/state files remain private; this journal contains only sanitized results.
- Required resource provider registrations initially were missing. With authorization, submitted registration for Compute, Network, Key Vault, Operational Insights, Insights, Managed Identity, App and Container Registry. Initial verification showed Insights and Managed Identity registered; the other six were registering. All eight registrations were subsequently verified in the existing lab subscription.
- Budget target: USD 40/month for the labs; use small resources, deallocate test compute and scale the demo to zero when idle. A budget target is not an enforced spending cap.

## Execution results

| Step | Observed result |
|---|---|
| Initial application CI | FAIL — container HTTP startup smoke check |
| Corrected application CI | PASS |
| Terraform provider initialization / validation | PASS |
| Mock bootstrap and application plans | PASS — 2 passed, 0 failed |
| Azure container app deployment, endpoint test and rollback | PASS — 12 provisioning creations, HTTPS checks, successful CD and restore of original digest |

### Incident 01 — Docker smoke test connection reset

The first GitHub Actions run built the image successfully but the immediate HTTP health check returned `curl: (56) Recv failure: Connection reset by peer`. This was consistent with a startup/readiness race; that inference is not proof of an application defect. Application unit tests and simulated release/rollback tests had passed.

**Fix:** Updated `.github/workflows/app-ci.yml` so the smoke check retries all transient curl errors, waits between attempts, limits connection and request time, writes a complete successful response to a file, validates its JSON with jq and captures container logs if readiness never succeeds. Commit `b87a2d70aea1e0a1c269a652995aed64eaf1907d`.

**Verification:** [Corrected Application CI run](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50618318054) and [Terraform static validation run](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50618317986) both completed successfully. Cloud Shell mock tests passed for bootstrap and app configuration. The [original run](https://github.com/Rafaleto3/azure-devops-automated-deployment/actions/runs/50617617117) is retained, not hidden.

### Shared deployment blocker

The initial Graph token-acquisition timeout was overcome during the shared lab setup. Both DevOps Terraform applies succeeded. A later refreshed drift plan timed out accessing Graph again, so that plan remains unverified. See [current evidence](EVIDENCE.md).

## Interview discussion

Explain how the application is packaged into an immutable container, how CI validates code and image health, how the readiness race affected the last CI step, and why bounded retries plus diagnostic logs are better than a fixed arbitrary sleep. Explain the design of the OIDC deployment identity, scoped registry roles, Container Apps revisions and release rollback. Distinguish simulated rollback from the subsequent verified manually dispatched automated live Azure rollback.

## Subsequent results

- Bootstrap and application provisioning, known-good digest, revised digest, HTTPS smoke tests, actual Azure Monitor Requests metric and successful rollback are recorded in [EVIDENCE.md](EVIDENCE.md).
- Remaining checks: new Vercel preview parity, actual Azure Pipelines run, automatic rollback-on-failure branch, Log Analytics query/ingestion, refreshed Terraform plan and cost actuals.
