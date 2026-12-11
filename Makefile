# PlatformPilot Makefile
# ENV is "local" (kind, applied) or "gcp-dev" (validate only).
ENV ?= local
TF_DIR := terraform/envs/$(ENV)
ENVS := $(wildcard terraform/envs/*)
MODULES := $(patsubst %/main.tf,%,$(wildcard terraform/modules/*/main.tf))

# Use backend.hcl (remote state in GCS) when the env has one.
BACKEND := $(if $(wildcard $(TF_DIR)/backend.hcl),-backend-config=backend.hcl,)

.PHONY: help fmt validate lint plan apply destroy state-bucket app-run app-test helm-lint

help:
	@echo "Targets: fmt validate lint plan apply destroy state-bucket app-run app-test helm-lint"
	@echo "Use ENV=local (default) or ENV=gcp-dev"
	@echo "First time on GCP: make state-bucket PROJECT=<id> REGION=us-central1"

fmt:
	terraform fmt -recursive terraform/

# Init without a backend so this works offline and with no cloud credentials.
validate:
	@set -e; for d in $(MODULES) $(ENVS); do \
		echo "==> validate $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null; \
		terraform -chdir=$$d validate; \
	done

lint:
	tflint --init --config=$(CURDIR)/.tflint.hcl
	tflint --recursive --config=$(CURDIR)/.tflint.hcl
	checkov -d terraform/ --quiet --framework terraform

plan:
	terraform -chdir=$(TF_DIR) init -input=false $(BACKEND)
	terraform -chdir=$(TF_DIR) plan -out=tfplan

# Apply only the saved plan you already read. Both targets ask for "yes".
apply:
	@read -p "Apply $(ENV)? Type 'yes' to continue: " ok && [ "$$ok" = "yes" ]
	terraform -chdir=$(TF_DIR) apply tfplan

destroy:
	@read -p "DESTROY $(ENV)? Type 'yes' to continue: " ok && [ "$$ok" = "yes" ]
	terraform -chdir=$(TF_DIR) destroy

# One-time: versioned GCS bucket for Terraform state. Usage: make state-bucket PROJECT=<id> REGION=us-central1
state-bucket:
	@test -n "$(PROJECT)" && test -n "$(REGION)" || { echo "Set PROJECT and REGION"; exit 1; }
	gcloud storage buckets create gs://$(PROJECT)-tfstate --project=$(PROJECT) --location=$(REGION) \
		--uniform-bucket-level-access --public-access-prevention
	gcloud storage buckets update gs://$(PROJECT)-tfstate --versioning

app-run:
	cd app && uvicorn main:app --reload --port 8080

app-test:
	cd app && pytest -q

helm-lint:
	helm lint helm/runbook-assistant
	helm template rb helm/runbook-assistant >/dev/null
