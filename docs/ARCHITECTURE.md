# Architecture
```mermaid
flowchart LR
  Dev["Developer / Git"] --> CI["Node integration tests + container build"]
  Dev --> V["Vercel baseline • static + functions"]
  CI --> Gate["Manual GitHub environment gate"]
  Gate --> OIDC["Entra federated identity"]
  OIDC --> ACR["Azure Container Registry • private image"]
  OIDC --> APP["Azure Container Apps • HTTPS"]
  ACR -->|Runtime managed identity / AcrPull| APP
  APP --> Logs["Log Analytics"]
  Users["Demo users"] --> APP
  APP --> Smoke["Health & release verification"]
  Smoke -->|Failure| Restore["Restore preceding image"]
  Restore --> APP
```
The pipeline is deliberately manual for deployment. CI runs with read-only repository permissions, not Azure privileges. Single-revision mode is a lab simplification; production workloads may use canaries, multiple revisions, traffic splitting, strong image signing, private networking and WAF.
