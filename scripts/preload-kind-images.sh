#!/usr/bin/env bash
# Local-only; no registry publishing or cloud resources.
set -euo pipefail
cluster="${1:-roboshop-ci}"
[[ "$(kubectl config current-context)" == "kind-$cluster" ]] || { echo "Refusing to operate on non-kind context" >&2; exit 2; }
cd "$(dirname "$0")/.."
mkdir -p runtime-evidence
kubectl kustomize k8s/argocd-manifests/roboshop-dev |
python3 -c 'import sys,yaml; print("\n".join(sorted({c["image"] for d in yaml.safe_load_all(sys.stdin) if d and d["kind"]=="Deployment" for c in d["spec"]["template"]["spec"]["containers"]})))' > runtime-evidence/images.txt
# Pull with per-image status; inspect output so absent tags are obvious.
while IFS= read -r img; do
  echo "Pulling $img"
  docker pull "$img"
  docker image inspect "$img" --format '{{json .RepoDigests}}'
  kind load docker-image "$img" --name "$cluster"
done < runtime-evidence/images.txt
