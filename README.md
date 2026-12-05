# PlatformPilot

A small, production-style GKE platform built with Terraform, plus two small AI helpers:
a **Runbook Assistant** (FastAPI + Claude) and an **AI Plan Reviewer** for `terraform plan` on PRs.

## Status
GKE modules are validated and security-scanned; the full stack is applied on kind.
Ready to apply on a GCP project.

| Part | Where it runs |
|------|---------------|
| `terraform/envs/local` | Applied on a local kind cluster |
| `terraform/envs/gcp-dev` | Validated only (`validate`, `tflint`, `checkov`) |

## Quick start
```bash
make validate   # check all Terraform envs offline
make help       # list all commands
```

More docs (architecture, cost, teardown) are coming. See [ARCHITECTURE.md](ARCHITECTURE.md).
