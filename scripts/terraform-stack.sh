#!/usr/bin/env bash
# Explicitly initialize or operate one stack. No automatic apply.
set -euo pipefail
[[ $# -ge 2 ]] || { echo "Usage: STATE_BUCKET=... $0 <init|plan|apply|destroy|output> <stack> [terraform args]" >&2; exit 2; }
action="$1"; stack="$2"; shift 2
case "$action" in init|plan|apply|destroy|output) ;; *) exit 2 ;; esac
case "$stack" in 00-vpc|10-sg|20-sg-rules|21-cicd-tools|30-eks|40-bastion|50-access-entries|51-acm|60-frontend-alb|70-rds) ;; *) echo "Unknown stack: $stack" >&2; exit 2 ;; esac
: "${STATE_BUCKET:?Set STATE_BUCKET to your own versioned state bucket}"
export TF_VAR_project="${PROJECT:-roboshop}"
export TF_VAR_environment="${ENVIRONMENT:-dev}"
export TF_VAR_aws_region="${AWS_REGION:-us-east-1}"
cd "$(dirname "$0")/../terraform/roboshop-infra-eks-dev/$stack"
terraform init -reconfigure -input=false \
  -backend-config="bucket=$STATE_BUCKET" \
  -backend-config="region=${STATE_REGION:-$TF_VAR_aws_region}" \
  -backend-config="key=$TF_VAR_project/$TF_VAR_environment/$stack.tfstate"
[[ "$action" == init ]] || terraform "$action" "$@"
