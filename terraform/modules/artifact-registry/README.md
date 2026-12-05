# artifact-registry module

Private Docker repository for app images.

Creates: one Docker repository with immutable tags, cleanup policies, labels,
optional CMEK, and repo-level reader/writer IAM bindings.

Security and cost choices:
- Immutable tags: a deployed tag can never be silently replaced.
- Access is granted on the repository, not the whole project.
- Cleanup policies keep the last N versions and delete old untagged images.
- CMEK is optional (`kms_key_name`). Google-managed encryption is the default
  to avoid KMS cost in dev; set a key for prod.

## Inputs
| Name | Description | Default |
|------|-------------|---------|
| `project_id` | GCP project ID | required |
| `region` | Repository region | required |
| `repository_id` | Repository name | required |
| `labels` | Must include `env`, `owner` (`managed_by` added) | required |
| `description` | Repository description | set |
| `kms_key_name` | CMEK key, or `null` | `null` |
| `keep_recent_versions` | Versions always kept | `10` |
| `untagged_max_age_days` | Delete untagged after N days | `14` |
| `readers` | Map of members with pull access | `{}` |
| `writers` | Map of members with push access | `{}` |

## Outputs
`repository_id`, `repository_url`
