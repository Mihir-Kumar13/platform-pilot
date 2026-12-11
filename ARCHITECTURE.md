# PlatformPilot: Architecture

One-day project that maps directly to a GKE / Terraform / GCP platform role.

## Diagram

```
                      Developer
                          │  git push / PR
                          ▼
                ┌──────────────────────┐
                │   GitHub Actions     │
                │ fmt · validate ·     │      LLM API
                │ tflint · checkov ·   │◄────(plan risk summary)
                │ plan · AI review     │
                └─────────┬────────────┘
        Workload Identity │ Federation (no keys)
                          ▼
 ┌───────────────────────── GCP Project ──────────────────────────┐
 │                                                                │
 │  GCS (tf state)    Artifact Registry     Secret Manager        │
 │                          │ image               │ API key       │
 │  ┌────────────── VPC (custom, private) ───────┼────────────┐   │
 │  │  Cloud NAT                                 │            │   │
 │  │   ┌─────────── GKE (private, WI on) ───────▼─────────┐  │   │
 │  │   │ ns: platform      ns: team-a (self-service)      │  │   │
 │  │   │  runbook-assistant  quota · RBAC · NetworkPolicy │  │   │
 │  │   │  (Helm, FastAPI)                                 │  │   │
 │  │   └───────────────────────────────────────────────────┘ │   │
 │  └─────────────────────────────────────────────────────────┘   │
 └────────────────────────────────────────────────────────────────┘
                          ▲
                  docs/runbooks/*.md  (knowledge base for the assistant)
```

## Components and the JD line each one proves

| Component | What it does | JD requirement covered |
|---|---|---|
| `modules/gke` | Private cluster, node pool, WI, release channel, maintenance window | Design GKE with Terraform; upgrades and patching |
| `modules/network` | VPC, subnet, secondary ranges, NAT, firewall | GCP networking |
| `modules/iam` | Dedicated least-privilege service accounts | IAM and security |
| `modules/team-namespace` | One block gives a team a namespace, quota, RBAC, NetworkPolicy | Self-service platform automation |
| `.github/workflows` | PR checks, gated apply, app deploy | CI/CD for infrastructure |
| `helm/runbook-assistant` | Reusable chart with probes, limits, WI annotation | Helm, deployment standards |
| `docs/runbooks` + `upgrade_check.sh` | Upgrade, NotReady, CrashLoop runbooks | Runbooks, troubleshooting |
| `plan_reviewer.py` | AI risk summary on every plan | AI angle, Python scripting |
| Runbook Assistant | Answers ops questions from runbooks | AI angle, workload on the platform |

## Data flow
1. PR opened → Actions authenticates to GCP with WIF → runs checks and `terraform plan`.
2. `plan_reviewer.py` flags risky changes by rules, then asks the LLM (OpenAI or Anthropic) for a short summary → posted as PR comment.
3. Merge → approver clicks approve → `terraform apply` on the saved plan.
4. App change → image built and pushed → Helm deploys with `--atomic`.
5. In cluster, the pod reads the API key from Secret Manager through Workload Identity, then answers `/ask` using runbook text as context.

## Cost control
Zonal cluster, one small spot node pool, no load balancer (use `kubectl port-forward`). Run `make destroy` after the demo and keep screenshots for the README.

## Resume bullets (pick 3-4)
- Built a reusable Terraform module set (network, private GKE, IAM, Artifact Registry) provisioning a hardened GKE cluster on GCP with Workload Identity, shielded nodes, release channel, and maintenance windows.
- Implemented keyless CI/CD with GitHub Actions and Workload Identity Federation: PR pipeline (fmt, validate, tflint, checkov, plan) and approval-gated apply, with Helm deploys using atomic rollbacks.
- Created a self-service `team-namespace` Terraform module that onboards a team with namespace, resource quota, RBAC, and NetworkPolicy from a single module block.
- Developed an AI plan-review step (Python + OpenAI/Anthropic API) that flags destructive and IAM changes in `terraform plan` output and posts a risk summary on pull requests.
- Deployed an LLM-powered runbook assistant on GKE via a Helm chart, secrets from Secret Manager, and wrote upgrade and troubleshooting runbooks.

## Interview talking points
- **Why private cluster + WI?** No exposed nodes, no key files; pods get only the GCP permissions they need.
- **Why WIF for GitHub?** Short-lived tokens instead of stored service account keys.
- **How do you upgrade GKE safely?** Release channel, maintenance window, surge upgrade settings, test in dev first, check deprecated APIs, runbook in `docs/runbooks/gke-upgrade.md`.
- **What if the AI step is down?** CI still passes; rule-based flags are posted. AI is advisory, never a gate.
- **What would you add next?** Multi-env promotion, ArgoCD, Config Connector, policy-as-code with OPA or Gatekeeper.