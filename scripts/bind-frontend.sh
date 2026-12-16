#!/usr/bin/env bash
# Optional AWS-only integration. Requires the AWS Load Balancer Controller and its CRDs.
set -euo pipefail
ns="roboshop-${ENVIRONMENT:-dev}"
arn="$(aws ssm get-parameter --name "/${PROJECT:-roboshop}/${ENVIRONMENT:-dev}/frontend_target_group_arn" --query Parameter.Value --output text --region "${AWS_REGION:-us-east-1}")"
[[ "$arn" == arn:aws*:elasticloadbalancing:*:targetgroup/* ]] || { echo "Invalid target group ARN" >&2; exit 2; }
# Render only. Review, then pipe into kubectl apply if you intentionally created the ALB.
cat <<YAML
apiVersion: elbv2.k8s.aws/v1beta1
kind: TargetGroupBinding
metadata:
  name: frontend
  namespace: $ns
spec:
  serviceRef:
    name: frontend
    port: 80
  targetGroupARN: $arn
  targetType: ip
YAML
