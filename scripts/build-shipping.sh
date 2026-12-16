#!/usr/bin/env bash
# Rebuild original upstream Java service with an explicit credentials contract.
set -euo pipefail
image="${1:-roboshop-local/shipping:1.0.0}"
root="$(cd "$(dirname "$0")/.." && pwd)"
revision=55292e2199f2fb00a165b1f7d3045fe7f8922038
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp/source"
git -C "$tmp/source" remote add origin https://github.com/instana/robot-shop.git
git -C "$tmp/source" fetch --depth 1 origin "$revision"
git -C "$tmp/source" checkout --detach FETCH_HEAD
test "$(git -C "$tmp/source" rev-parse HEAD)" = "$revision"
git -C "$tmp/source" apply --check "$root/services/shipping/modernization.patch"
git -C "$tmp/source" apply "$root/services/shipping/modernization.patch"
# No registry push. The patch adds shipping calculation and cart HTTP tests.
# The kind checkout test also exercises actual SQL queries and cart integration.
docker build --pull -f "$root/services/shipping/Dockerfile" -t "$image" "$tmp/source/shipping"
echo "Shipping upstream revision: $revision"
