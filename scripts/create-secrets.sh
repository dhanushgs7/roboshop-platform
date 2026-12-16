#!/usr/bin/env bash
# Create namespaced credentials out-of-band. No values are written to Git.
set -euo pipefail
umask 077
namespace="${1:-roboshop-dev}"
case "$namespace" in roboshop-dev|roboshop-sit|roboshop-uat|roboshop-prod) ;; *) echo "Invalid namespace" >&2; exit 2 ;; esac
command -v kubectl >/dev/null
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
echo "Target context: $(kubectl config current-context), namespace: $namespace"
read -r -p "Type $namespace to continue: " confirmation
[[ "$confirmation" == "$namespace" ]] || exit 1
# Prompt in a private terminal; do not paste these values in CI or shell history.
read -r -p 'MySQL application username (non-root): ' mysql_user
read -r -s -p 'MySQL application password (match the shipping image contract): ' mysql_pass; echo
read -r -s -p 'MySQL root password: ' mysql_root; echo
read -r -p 'RabbitMQ application username (not guest): ' rabbit_user
read -r -s -p 'RabbitMQ application password: ' rabbit_pass; echo
[[ -n "$mysql_user" && "$mysql_user" != root && -n "$mysql_pass" && -n "$mysql_root" && "$mysql_root" != "$mysql_pass" && -n "$rabbit_user" && "$rabbit_user" != guest && -n "$rabbit_pass" ]] || { echo "Credentials must be nonempty, dedicated, and non-root/non-guest." >&2; exit 2; }
printf %s "$mysql_user" > "$tmp/mysql-user"
printf %s "$mysql_pass" > "$tmp/mysql-pass"
printf %s "$mysql_root" > "$tmp/mysql-root"
printf %s "$rabbit_user" > "$tmp/rabbit-user"
printf %s "$rabbit_pass" > "$tmp/rabbit-pass"
unset mysql_user mysql_pass mysql_root rabbit_user rabbit_pass
kubectl create namespace "$namespace" --dry-run=client -o yaml | kubectl apply -f -
# Refuse accidental rotation of an initialized database; change credentials in DB first.
if kubectl -n "$namespace" get secret mysql-credentials >/dev/null 2>&1 || kubectl -n "$namespace" get secret rabbitmq-credentials >/dev/null 2>&1; then
  echo "Credential Secrets already exist. Rotate in the applications/databases first; not overwriting." >&2
  exit 1
fi
kubectl -n "$namespace" create secret generic mysql-credentials --from-file=username="$tmp/mysql-user" --from-file=password="$tmp/mysql-pass" --from-file=rootPassword="$tmp/mysql-root"
kubectl -n "$namespace" create secret generic rabbitmq-credentials --from-file=username="$tmp/rabbit-user" --from-file=password="$tmp/rabbit-pass"
