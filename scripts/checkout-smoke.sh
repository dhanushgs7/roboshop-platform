#!/usr/bin/env bash
# A synthetic test purchase on a disposable/local demo namespace only.
set -euo pipefail
ns="${1:-roboshop-dev}"
[[ "$(kubectl config current-context)" == kind-* ]] || { echo 'Refusing synthetic checkout on a non-kind cluster' >&2; exit 2; }
[[ "$ns" == roboshop-dev ]] || { echo 'Use the disposable dev namespace' >&2; exit 2; }
# Prohibit real payment calls: the demo gateway must point to the local frontend.
gateway="$(kubectl -n "$ns" get configmap payment -o jsonpath='{.data.PAYMENT_GATEWAY}')"
[[ "$gateway" == http://frontend/health ]] || { echo 'Local fake gateway configuration is missing' >&2; exit 2; }
for _ in {1..30}; do
  if kubectl -n "$ns" exec deployment/rabbitmq -- rabbitmqctl -q list_queues name consumers 2>/dev/null | grep -Eq '^orders[[:space:]]+[1-9][0-9]*$'; then break; fi
  sleep 2
done
kubectl -n "$ns" exec deployment/rabbitmq -- rabbitmqctl -q list_queues name consumers | grep -E '^orders[[:space:]]+[1-9][0-9]*$'
tmp="$(mktemp -d)"
kubectl -n "$ns" port-forward svc/frontend 18081:80 >"$tmp/forward.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -rf "$tmp"' EXIT
for _ in {1..30}; do
  if curl -fsS --max-time 2 http://127.0.0.1:18081/health >/dev/null 2>&1; then break; fi
  sleep 1
done
python3 scripts/checkout-smoke.py --base http://127.0.0.1:18081 > "$tmp/result.json"
cat "$tmp/result.json"
order="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["orderid"])' < "$tmp/result.json")"
# Do not print unrestricted logs; check that the synthetic order reached dispatch.
for _ in {1..30}; do
  if kubectl -n "$ns" logs deployment/dispatch --tail=100 | grep -Fq "$order"; then
    echo "PASS: dispatch consumed order $order"
    exit 0
  fi
  sleep 2
done
echo 'FAIL: no matching dispatch event observed' >&2
exit 1
