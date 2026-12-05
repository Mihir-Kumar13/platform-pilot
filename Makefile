# PlatformPilot Makefile
# ENV is "local" (kind, applied) or "gcp-dev" (validate only).
ENV ?= local
TF_DIR := terraform/envs/$(ENV)
ENVS := $(wildcard terraform/envs/*)
MODULES := $(patsubst %/main.tf,%,$(wildcard terraform/modules/*/main.tf))

.PHONY: help fmt validate lint plan apply destroy app-run app-test helm-lint

help:
	@echo "Targets: fmt validate lint plan apply destroy app-run app-test helm-lint"
	@echo "Use ENV=local (default) or ENV=gcp-dev"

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
	terraform -chdir=$(TF_DIR) init -input=false
	terraform -chdir=$(TF_DIR) plan -out=tfplan

# gcp-dev is never applied: there is no GCP billing account (see CLAUDE.md).
apply: guard-gcp
	@read -p "Apply $(ENV)? Type 'yes' to continue: " ok && [ "$$ok" = "yes" ]
	terraform -chdir=$(TF_DIR) apply tfplan

destroy: guard-gcp
	@read -p "DESTROY $(ENV)? Type 'yes' to continue: " ok && [ "$$ok" = "yes" ]
	terraform -chdir=$(TF_DIR) destroy

guard-gcp:
	@if [ "$(ENV)" = "gcp-dev" ]; then echo "gcp-dev is validate-only. Refusing."; exit 1; fi

app-run:
	cd app && uvicorn main:app --reload --port 8080

app-test:
	cd app && pytest -q

helm-lint:
	helm lint helm/runbook-assistant
	helm template rb helm/runbook-assistant >/dev/null
