# Azure DevOps Automated Deployment — Vercel to Azure
A self-contained, original portable status application for Azure DevOps and Cloud Automation Engineer roles. The same two API contracts run as Vercel functions or on a non-root Node.js container. The app displays platform, health and release. It is a demo migration, not a change to the live Corvynt website.

**Status:** Azure lab infrastructure and Container App deployed successfully (12 creations across two provisioning phases). GitHub Actions CI passed; the first CD failed on a federated identity subject mismatch, then the corrected CD successfully shipped a new version in 2m49s. A manually dispatched rollback restored the original image in 1m42s. Both release versions independently passed HTTPS health and version checks; Azure Monitor Requests telemetry is verified. [Live demo](https://app-azdevops-rr261220.happyfield-046f14c6.eastus.azurecontainerapps.io/) | [Live evidence, failures, repairs and interview walkthrough](docs/EVIDENCE.md). Not yet verified: Vercel preview/parity, direct Azure Pipelines execution, Log Analytics ingestion, automatic rollback-on-failure and the final refreshed Terraform drift plan (Cloud Shell authentication timeout). The original Corvynt website was not modified.

[Architecture](docs/ARCHITECTURE.md) | [Common deployment/cleanup](docs/DEPLOYMENT.md) | [Evidence log](docs/EVIDENCE.md)

**Recruiter demo:** [48-second evidence walkthrough and source links](docs/DEMONSTRATION.md).

## Local application and CI
Node 22+, Docker, Terraform and Azure CLI required for their respective stages. Run `npm test` and `python3 test/test_release.py -v`, then `npm start`; open http://localhost:8080. Optional: `docker build -t demo . && docker run --rm -p 8080:8080 demo`.
The GitHub CI and alternative Azure Pipelines YAML run tests and build an OCI image without cloud credentials.

## Establish the Vercel baseline
Import this repository into a new disposable Vercel project (Other framework; static output public; no build command required). Verify /, /api/healthz and /api/version on the preview URL. Take redacted screenshots and do not transfer any real domain or DNS record.

## Azure provisioning: two phases
1. Create a new GitHub repository, push these files, and create environment **azure-lab**. Restrict deployment branch to main; enable required reviewers where your GitHub plan supports it. No automatic deployment on pushes.
2. Follow docs/DEPLOYMENT.md in a lab subscription. Set `github_repository` to the exact case-sensitive OIDC repository component. New GitHub repositories use `owner@OWNER-ID/repo@REPO-ID` (immutable); older repositories may use `owner/repo` (legacy). Check the subject format in the [GitHub OIDC reference](https://docs.github.com/en/actions/reference/security/oidc); choose a unique suffix and leave deploy_app=false. Apply only the preliminary resources. You need rights to assign scoped Azure RBAC roles and push an image into the lab ACR (ask lab subscription administrator).
3. From the repository root, after Terraform phase 1 succeeds:
   ```bash
   ACR=$(terraform -chdir=infra output -raw acr_name)
   CTX=$(mktemp -d)
   cp Dockerfile package.json server.js "$CTX/"
   cp -R src public "$CTX/"
   (cd "$CTX" && az acr build --registry "$ACR" --image demo:bootstrap --build-arg APP_VERSION=bootstrap -f Dockerfile .)
   ```
   ACR Tasks builds can incur charges or require extra permissions. Alternatively `az acr login -n "$ACR"` then build/push with Docker and APP_VERSION=bootstrap. The bootstrap tag is a known-good baseline; never overwrite it. Allow role assignments to propagate.
4. Set deploy_app=true in infra/terraform.tfvars, re-plan and apply. Verify the app URL and both API routes. If registry auth is rejected, confirm scoped AcrPull and allow propagation before retrying. Azure Container Apps uses a user-assigned runtime identity for private registry pulls.
5. Configure GitHub environment secrets: AZURE_CLIENT_ID (Terraform github_client_id), AZURE_TENANT_ID and AZURE_SUBSCRIPTION_ID (your lab IDs). Repository/environment variables: ACR_NAME, AZURE_RG (resource_group output) and CONTAINER_APP (app_name). No client secret/password. The federation is bound to the exact repository and `azure-lab` environment; use the actual immutable or legacy subject, not wildcards.
6. On main, manually dispatch Deploy approved lab release. The workflow runs tests, authenticates via OIDC, builds a uniquely tagged image, pushes to ACR and deploys its digest. It polls both health and version. A failure attempts to restore the previous image and returns a failed job; inspect any failed recovery immediately.
7. Modify the app harmlessly, commit on main, dispatch a second release, validate the new release. Dispatch Roll back lab release with the preceding trusted tag; record both observed versions and screenshots. Test failure handling in the isolated lab only (e.g., an app that returns unhealthy while keeping the previous image intact).
8. Inspect [KQL](docs/monitoring.kql), Container Apps revision history and pipeline logs. Destroy with the Terraform instructions; remove the Vercel demo too when finished.

## Cost & security
This public demo contains no user records or authentication secrets. The app scales to zero but ACR, environment usage, log ingestion, image builds and networking may incur costs. Keep deployments short, cap log ingestion where supported, set a budget/alert, and destroy. The ACR has a public endpoint with authentication and admin credentials disabled; production could use private connectivity. Initial bootstrap uses a trusted tag; subsequent releases use digests. Keep trusted tags until rollback is tested. In production pin actions and base images to reviewed immutable digests; review role permissions and protect the deployment environment. Terraform ignores the app image only, because the pipeline manages it.
## References
- https://learn.microsoft.com/en-us/azure/developer/github/connect-from-azure-openid-connect
- https://learn.microsoft.com/en-us/azure/container-apps/github-actions
- https://learn.microsoft.com/en-us/azure/container-apps/managed-identity-image-pull

Local verification results: [LOCAL_VALIDATION.md](docs/LOCAL_VALIDATION.md).
