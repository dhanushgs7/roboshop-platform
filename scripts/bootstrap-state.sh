#!/usr/bin/env bash
# An explicit AWS action: creates/configures a state bucket (may incur charges).
set -euo pipefail
: "${STATE_BUCKET:?Choose a globally unique bucket you own}"
region="${STATE_REGION:-${AWS_REGION:-us-east-1}}"
account="$(aws sts get-caller-identity --query Account --output text)"
echo "AWS account $account; bucket $STATE_BUCKET; region $region."
read -r -p "Type the bucket name to continue: " confirm
[[ "$confirm" == "$STATE_BUCKET" ]] || exit 1
if ! aws s3api head-bucket --bucket "$STATE_BUCKET" --expected-bucket-owner "$account" 2>/dev/null; then
  if [[ "$region" == us-east-1 ]]; then
    aws s3api create-bucket --bucket "$STATE_BUCKET" --region "$region"
  else
    aws s3api create-bucket --bucket "$STATE_BUCKET" --region "$region" --create-bucket-configuration "LocationConstraint=$region"
  fi
fi
aws s3api put-public-access-block --bucket "$STATE_BUCKET" --expected-bucket-owner "$account" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-versioning --bucket "$STATE_BUCKET" --expected-bucket-owner "$account" --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$STATE_BUCKET" --expected-bucket-owner "$account" --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
