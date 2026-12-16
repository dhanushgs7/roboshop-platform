#!/usr/bin/env bash
# Offline checks always run; optional CLI checks require installed tools.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/validate.py
python3 -m unittest discover -s scripts -p 'test_*.py' -v
python3 -m unittest discover -s services/dispatch -p 'test_*.py' -v
for f in scripts/*.sh; do bash -n "$f"; done
if command -v kubectl >/dev/null; then
  mkdir -p rendered
  for env in dev sit uat prod; do
    kubectl kustomize "k8s/argocd-manifests/roboshop-$env" > "rendered/$env.yaml"
    python3 scripts/validate.py --rendered "rendered/$env.yaml" --environment "$env"
  done
else
  echo "SKIP: kubectl not installed; render/schema checks run in GitHub Actions."
fi
if command -v terraform >/dev/null; then
  for stack in terraform/roboshop-infra-eks-dev/*; do
    terraform -chdir="$stack" init -backend=false -input=false -lockfile=readonly
    terraform -chdir="$stack" validate
  done
else
  echo "SKIP: Terraform not installed; full provider validation runs in GitHub Actions."
fi
