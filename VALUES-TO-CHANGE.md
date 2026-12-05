# VALUES-TO-CHANGE.md

This file documents all values that must be changed from the trainer's defaults to your environment before running Terraform or any other component.

## Mandatory Changes

### 1. S3 Remote State Bucket
- **Trainer's value**: `remote-state-90s-dev`
- **Your value**: `roboshop-terraform-state-357229908934` (you create this bucket)
- **Location**: Every `provider.tf` file in `terraform/roboshop-infra-eks-dev/*` folders
- **Action**: Create the S3 bucket in us-east-1 with versioning and server-side encryption, then update the bucket name in all `provider.tf` files

### 2. Domain Name and Route53 Hosted Zone
- **Trainer's domain**: `daws90s.shop`
- **Trainer's zone ID**: `Z066634718QLHEIVTAD6S`
- **Your domain**: `daws90s.shop` (use the existing zone ID from your AWS account)
- **Location**: 
  - `variables.tf` in `40-databases`, `60-catalogue`, `70-acm`, `80-frontend-alb`, `90-components` folders
  - Hardcoded strings in `main.tf` of `50-backend-alb` and `80-frontend-alb` folders
- **Action**: Use your registered domain and its Route53 hosted zone ID

### 3. SSH/Bastion Access IP
- **Trainer's value**: `MY-IP/32`
- **Your value**: Your public IP or CIDR (e.g., `203.0.113.25/32`)
- **Location**: `10-sg/main.tf` and `30-bastion/main.tf` files
- **Action**: Replace with your actual public IP for SSH access to the bastion host

### 4. AWS Region
- **Trainer's value**: `us-east-1`
- **Your value**: `us-east-1` (keep as is)

### 5. Domain Name in DNS Records
- **Trainer's value**: `daws90s.shop` 
- **Your value**: `daws90s.shop` (if using the same domain) or your registered domain
- **Location**: `80-frontend-alb/main.tf` and `60-frontend-alb/main.tf` files (A record for `*.daws90s.shop`)
- **Action**: Update the wildcard A record to point to your domain

## Optional Values

### 5. AWS Account ID
- **Trainer's value**: Implicitly your AWS account ID
- **Your value**: Your AWS account ID (12-digit number)
- **Location**: All IAM role ARNs in `argocd/`, `cicd/jenkins/`, and `monitoring/prometheus/` files
- **Action**: Replace with your actual account ID

### 5. AWS Credentials
- **Trainer's value**: Implicitly configured in your environment
- **Your value**: Your AWS access key ID and secret access key
- **Location**: All AWS provider configurations
- **Action**: Ensure your credentials are properly configured in your environment

### 6. Kubernetes Cluster Name
- **Trainer's value**: `roboshop` (or similar)
- **Your value**: Your preferred EKS cluster name
- **Location**: `30-eks/main.tf` and `argocd/` manifests
- **Action**: Update cluster name if different

### 6. IAM Roles and Policies
- **Trainer's value**: Specific IAM roles with predefined policies
- **Your value**: Roles with appropriate permissions for Terraform, Jenkins, ArgoCD, and monitoring
- **Location**: `argocd/`, `cicd/jenkins/`, `monitoring/prometheus/` files
- **Action**: Create or modify IAM roles to match your security requirements

## Implementation Order

1. Create S3 bucket for remote state
2. Configure Terraform backend in all `provider.tf` files
3. Run Terraform in order: 00-vpc → 10-sg → 20-sg-rules → 30-bastion → 40-databases → 50-backend-alb → 60-catalogue → 70-acm → 80-frontend-alb → 90-components
4. Build and push Docker images
5. Apply K8s manifests
6. Deploy ArgoCD
7. Configure Jenkins CI
8. Deploy Prometheus monitoring

## Notes
- All SSM parameters are written to `/roboshop/dev/<key>` format
- Each Terraform module has its own S3 state file with unique key
- The `90-components` folder uses a reusable module to deploy all 10 services
- DNS records must match the domain name used in ACM certificate