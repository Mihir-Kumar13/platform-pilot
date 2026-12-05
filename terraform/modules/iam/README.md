# iam module

Dedicated, least-privilege service accounts plus keyless auth for pods and CI.

Creates:
- Service accounts from a map, with additive project role bindings.
- Optional GKE Workload Identity bindings (Kubernetes SA -> Google SA).
- Optional GitHub Actions Workload Identity Federation (pool + OIDC provider),
  restricted to one repository.

Security choices:
- No service account keys anywhere.
- Validation rejects `owner`, `editor`, `securityAdmin`, `serviceAccountUser`
  and `serviceAccountTokenCreator` at project level.
- `workloadIdentityUser` is granted on the service account, not the project.
- The WIF provider's `attribute_condition` pins both the repo and the OIDC `sub`
  claim (default: `main` branch and `pull_request`), so other repos and other
  branches cannot get tokens. Wildcards are rejected.
- `CKV_GCP_125` is skipped with a reason: checkov cannot resolve the built
  condition when the module is scanned alone.

Note: service accounts and WIF pools do not support labels.

## Inputs
| Name | Description | Default |
|------|-------------|---------|
| `project_id` | GCP project ID | required |
| `service_accounts` | Map of `account_id => { display_name, description, project_roles }` | `{}` |
| `workload_identity_bindings` | Map of `{ service_account, k8s_namespace, k8s_service_account }` | `{}` |
| `github_wif` | `{ repository, service_account, allowed_subjects, pool_id, provider_id }` or `null` | `null` |

## Outputs
`service_account_emails`, `service_account_members`, `github_wif_provider`
