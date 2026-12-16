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
failed=()
while IFS= read -r img; do
  if [[ "$img" == roboshop-local/dispatch:1.0.0 ]]; then
    python3 -m unittest discover -s services/dispatch -p 'test_*.py'
    if ! docker build -t "$img" services/dispatch; then failed+=("$img"); continue; fi
  else
    echo "Pulling $img"
    if ! docker pull "$img"; then failed+=("$img"); continue; fi
  fi
  docker image inspect "$img" --format '{{json .RepoDigests}}'
  if ! kind load docker-image "$img" --name "$cluster"; then failed+=("$img"); fi
done < runtime-evidence/images.txt
if (( ${#failed[@]} )); then printf 'Failed images: %s\n' "${failed[@]}" | tee runtime-evidence/failed-images.txt; exit 1; fi
