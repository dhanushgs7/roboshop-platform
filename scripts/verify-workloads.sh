#!/usr/bin/env bash
# Read-only health checks, using a temporary local port-forward.
set -euo pipefail
ns="${1:-roboshop-dev}"
case "$ns" in roboshop-dev|roboshop-sit|roboshop-uat|roboshop-prod) ;; *) exit 2;; esac
for svc in mongodb mysql redis rabbitmq catalogue user cart shipping payment frontend dispatch; do
  kubectl -n "$ns" rollout status "deployment/$svc" --timeout=300s
done
kubectl -n "$ns" get deployment,pod,svc,pvc
log="$(mktemp)"
kubectl -n "$ns" port-forward svc/frontend 18080:80 >"$log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -f "$log"' EXIT
for _ in {1..30}; do
  if curl -fsS --max-time 2 http://127.0.0.1:18080/health >/dev/null 2>&1; then break; fi
  sleep 1
done
curl -fsS --max-time 10 http://127.0.0.1:18080/health >/dev/null
curl -fsS --max-time 10 http://127.0.0.1:18080/api/catalogue/products |
  python3 -c 'import json,sys; p=json.load(sys.stdin); assert isinstance(p,list) and p, "Expected seeded products"; print("Catalogue products:",len(p))'
echo 'Frontend and catalogue HTTP smoke checks passed. Use scripts/checkout-smoke.sh on a disposable kind cluster to verify checkout and dispatch.'
