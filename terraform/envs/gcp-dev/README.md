# envs/gcp-dev

Real GKE environment for short test runs in `us-central1`.

Creates: required APIs, VPC + NAT + firewall, service accounts (nodes, app, optional CI),
Artifact Registry, a private zonal GKE cluster with one Spot node pool,
an empty Secret Manager secret `llm-api-key`, and the Workload Identity link
from KSA `platform/runbook-assistant` to the app service account.

## Run it (about 1 hour, ~$0.10-0.30)
```bash
gcloud auth login && gcloud auth application-default login
make state-bucket PROJECT=<id> REGION=us-central1        # once
cp backend.hcl.example backend.hcl                       # set bucket
cp terraform.tfvars.example terraform.tfvars             # set project, IP
make plan ENV=gcp-dev                                     # read it
make apply ENV=gcp-dev                                    # type yes
# add your OpenAI (or Anthropic) key; it never goes into Terraform state
printf %s "$LLM_API_KEY" | gcloud secrets versions add llm-api-key --data-file=-
make destroy ENV=gcp-dev                                  # when done
```

## Inputs
| Name | Description | Default |
|------|-------------|---------|
| `project_id` | GCP project ID | required |
| `region` / `zone` | e.g. `us-central1` / `us-central1-a` | required |
| `owner` | Owner label | required |
| `master_authorized_networks` | Who can use kubectl, e.g. `{ laptop = "1.2.3.4/32" }` | required |
| `llm_provider` | `openai` or `anthropic` | `openai` |
| `env`, `name` | Naming | `dev`, `pilot` |
| `subnet_cidr`, `pods_cidr`, `services_cidr`, `master_ipv4_cidr` | Network ranges | set |
| `spot_nodes` | Spot VMs | `true` |
| `deletion_protection` | Block destroy | `false` (test env) |
| `app_namespace`, `app_k8s_service_account` | Workload Identity target | `platform`, `runbook-assistant` |
| `github_repository` | Enable keyless CI for `owner/repo` | `null` |

## Outputs
`cluster_name`, `get_credentials_command`, `registry_url`, `llm_provider`,
`llm_secret_id`, `app_gsa_email`, `github_wif_provider`
