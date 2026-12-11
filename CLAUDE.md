# CLAUDE.md — GKE AI Platform (PlatformPilot)

## What this project is
A small, production-style **GKE platform** built with Terraform on GCP, with two thin AI layers:
1. **Runbook Assistant**: a FastAPI service on GKE that answers ops questions from our own runbooks using an LLM API (OpenAI or Anthropic, set by `LLM_PROVIDER`).
2. **AI Plan Reviewer**: a CI step that reads `terraform plan` JSON and posts a risk summary on the PR.

The goal is to show real platform-engineering skills (GKE, Terraform modules, IAM, networking, CI/CD, Helm, self-service). The AI parts are small on purpose. **Do not over-build the AI side.**

## Run modes (IMPORTANT, read first)
The owner now has a GCP project with billing (`us-central1`). Two modes:
- **`envs/local` (applied on kind):** Terraform creates a **kind** cluster (Docker) and deploys with the `kubernetes` and `helm` providers. Free. Used for daily dev and in GitHub Actions.
- **`envs/gcp-dev` (applied on real GKE, short test runs):** network, IAM, private GKE, Artifact Registry, Secret Manager. Plan first, show the summary, apply only after the owner says yes. Tear down with `make destroy ENV=gcp-dev` right after testing (cost ~$0.50-1/day if left running).

Rules for these modes:
- Only claim "deployed on GKE" in docs after the owner has really applied it (keep screenshots). Until then say: "GKE modules validated and security-scanned; full stack applied on kind."
- Cloud-agnostic parts (`team-namespace` module, Helm chart, app, CI, plan reviewer) must work on kind. Do not put GCP-only calls in them; GKE-only settings go in a GKE values file.
- API key: on kind it comes from a Kubernetes Secret (created from an env var, never committed). On GKE it comes from Secret Manager secret `llm-api-key` via Workload Identity. Terraform creates the empty secret only; the owner adds the value with `gcloud secrets versions add` so it never lands in state.

## LLM provider (IMPORTANT)
The owner **cannot use Anthropic keys**. The AI parts must support a switch:
- `LLM_PROVIDER` = `openai` (default for this owner) or `anthropic`; `LLM_API_KEY` holds the key.
- Keep one tiny client wrapper with two branches; no frameworks (no LangChain).
- Terraform variable `llm_provider` in `envs/gcp-dev` records the choice (label on the secret, output for Helm).

## Target outcome (definition of done)
- `terraform apply` in `envs/local` creates a kind cluster, the `platform` namespace, and deploys the app with Helm.
- `terraform validate`, `tflint` and `checkov` pass on `envs/gcp-dev` (VPC, private GKE cluster, IAM, Artifact Registry) without credentials, and `envs/gcp-dev` applies cleanly on a real project.
- A PR triggers: fmt, validate, tflint, checkov, plan, AI risk comment.
- Merge to `main` triggers apply behind a manual approval (GitHub Environment).
- App image is built, pushed, and deployed with `helm upgrade --install --atomic`.
- `curl /ask` returns an answer grounded in `docs/runbooks/`.
- A new team namespace can be created by adding one module block (self-service).
- README has architecture diagram, cost note, and teardown steps.

## Tech stack
Local: Docker, kind, Terraform >= 1.6 (providers: `tehcyx/kind`, `hashicorp/kubernetes`, `hashicorp/helm`), Helm 3, GitHub Actions (with `helm/kind-action` for a real cluster in CI), Python 3.12 + FastAPI, OpenAI API (Anthropic optional via `LLM_PROVIDER`).
GCP (applied for short test runs): GKE Standard (zonal, spot node pool), Workload Identity, Workload Identity Federation for CI, Secret Manager, Artifact Registry.

## Repo layout
```
.
├── CLAUDE.md
├── ARCHITECTURE.md
├── Makefile
├── terraform/
│   ├── modules/
│   │   ├── network/            # VPC, subnet, secondary ranges, Cloud NAT, firewall
│   │   ├── gke/                # private cluster, node pool, WI, maintenance window
│   │   ├── iam/                # service accounts + least-privilege bindings
│   │   ├── artifact-registry/
│   │   └── team-namespace/     # self-service: namespace, quota, RBAC, NetworkPolicy
│   └── envs/
│       ├── local/              # kind cluster + namespaces + helm release (APPLIED)
│       └── gcp-dev/            # network + iam + gke + registry + secret (APPLIED for tests)
├── helm/runbook-assistant/     # Chart.yaml, values.yaml, templates/
├── app/                        # FastAPI app, Dockerfile, requirements.txt, tests/
├── scripts/
│   ├── plan_reviewer.py        # tf plan JSON -> risk summary (LLM, with rule-based fallback)
│   └── upgrade_check.sh        # lists GKE version, release channel, upgrade status
├── docs/runbooks/              # gke-upgrade.md, node-notready.md, pod-crashloop.md, ...
└── .github/workflows/          # pr.yml, apply.yml, app-deploy.yml
```

## Commands
- `make fmt` → `terraform fmt -recursive`
- `make validate` → init (no backend) + validate for every env
- `make lint` → tflint + checkov on `terraform/`
- `make plan ENV=dev` / `make apply ENV=dev` (apply asks for confirmation)
- `make app-run` → run FastAPI locally with uvicorn
- `make app-test` → pytest
- `make helm-lint` → `helm lint` + `helm template`
- `make destroy ENV=dev` → teardown (always confirm with the user first)

## Rules (follow strictly)
**Safety**
- NEVER run `terraform apply` or `destroy` without explicit user confirmation. Run `plan` first and show the summary.
- NEVER commit secrets, `*.tfstate`, `*.tfvars` (only `.tfvars.example`), or API keys. Keep `.gitignore` correct from the first commit.
- No long-lived service account keys. Use Workload Identity (pods) and Workload Identity Federation (GitHub Actions).

**Terraform**
- Pin provider and Terraform versions. Use remote state in a GCS bucket with versioning.
- Every module has `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, and a short README with inputs/outputs.
- No hardcoded project IDs, regions, or names. Everything comes from variables with descriptions and validation where useful.
- Use labels on all resources: `env`, `owner`, `managed_by=terraform`.
- Prefer `for_each` over `count`. Keep modules small and single-purpose.

**GKE security defaults**
- Private nodes, Workload Identity on, shielded nodes, release channel set (REGULAR), maintenance window set, network policy enabled, legacy metadata endpoints off, node SA is dedicated and least-privilege (not the default compute SA).

**App**
- Keep it ~100 lines. Retrieval = simple keyword/TF-IDF over markdown files. No vector DB.
- LLM key (`LLM_API_KEY`) comes from a K8s Secret on kind, or Secret Manager on GKE, at startup. Return a clear error if the key is missing.
- Add `/healthz` and `/readyz`. Container runs as non-root. Set CPU/memory requests and limits in Helm.

**Style**
- Short, clear comments that explain *why*. Plain simple English in docs.
- Small commits, one phase per commit, message format `phase-N: what changed`.

## Build order (one day, ~8 hours)
Work phase by phase. After each phase, run its **check** and stop to report before moving on.

| # | Phase | Time | Check |
|---|-------|------|-------|
| 0 | Repo skeleton, Makefile, `.gitignore`, install kind/terraform/helm/tflint/checkov | 30 min | `make validate` passes on empty envs |
| 1 | `network` + `iam` + `artifact-registry` modules (GCP) | 60 min | `validate`, `tflint`, `checkov` pass offline |
| 2 | `gke` module + `envs/gcp-dev` | 75 min | Same checks pass; README lists security defaults; `make plan ENV=gcp-dev` shows the expected resources |
| 3 | `envs/local`: kind cluster via Terraform | 30 min | `kubectl get nodes` works on the kind cluster |
| 4 | `app/` FastAPI + Dockerfile + runbooks | 60 min | Local `curl /ask` answers from runbooks |
| 5 | Helm chart + `team-namespace` module, applied on kind | 75 min | Pod Running; `/healthz` OK; new team namespace has quota and NetworkPolicy |
| 6 | GitHub Actions with a kind cluster in CI (pr.yml, app-deploy.yml) | 60 min | PR runs all checks; app deploys to kind inside the workflow |
| 7 | `plan_reviewer.py` → PR comment (use plan JSON from `envs/local` and a saved sample GKE plan) | 45 min | PR shows AI risk summary; destroy/IAM changes flagged HIGH |
| 8 | README, diagram, honest "what is applied vs validated" table | 15 min | README reviewed |

## plan_reviewer.py spec
- Input: `terraform show -json tfplan > plan.json`.
- Step 1 (no AI, deterministic): count create/update/delete/replace; flag **HIGH** for any delete/replace, IAM binding changes, firewall `0.0.0.0/0`, and node pool or cluster version changes.
- Step 2 (AI): send only the *redacted* summary (resource type, address, action; no secret values) to the LLM (`LLM_PROVIDER`). Ask for: plain-English summary, risks, rollback hint. Max ~200 words.
- Output: Markdown PR comment. If the API call fails, post the rule-based part only. CI must never fail because of the AI step.

## Pipelines spec
- `pr.yml`: checkout → WIF auth → fmt check → validate → tflint → checkov → plan → upload plan artifact → plan_reviewer → PR comment. Use `concurrency` to avoid parallel plans.
- `pr.yml` for `envs/gcp-dev` runs without cloud credentials: fmt, validate, tflint, checkov only (no plan, since no GCP). The `envs/local` plan runs normally.
- `app-deploy.yml`: on `app/**` or `helm/**` change: test → build image → create kind cluster with `helm/kind-action` → load image into kind → `helm upgrade --install --atomic --wait` → smoke test `/healthz` and `/ask`.
- Keep `apply.yml` for GCP as a documented template only (disabled, `if: false`), with Workload Identity Federation steps commented, so reviewers can see the intended design.

## Out of scope (do not add)
Multi-cluster, service mesh, vector databases, UIs, ArgoCD, multi-env promotion. Mention them in README under "Next steps" only.

## When unsure
Ask the user one short question. If it is a cost or destructive-action question, always ask.