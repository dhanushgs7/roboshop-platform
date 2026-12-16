# Deployment, validation and cleanup

## 0. Validate before spending

Use Terraform 1.13.3, Git, AWS CLI v2, Python 3, kubectl compatible with your cluster and Helm 3 when creating cloud resources. Scripts are Bash/WSL friendly. Run:

```bash
pip install -r requirements-dev.txt
bash scripts/validate.sh
```

Terraform CLI runs init with the backend disabled and validate for each stack. Kustomize rendering and schema checks run in GitHub Actions. Terraform formatting is a blocking CI check; run `terraform fmt -recursive terraform` and commit reviewed changes. Review the generated `.terraform.lock.hcl` files from CI; provider version and upstream module refs are pinned. No workflow applies Terraform.

## 1. Local Kubernetes (recommended)

Follow the root README. Verify the current context is local. Each environment uses one namespace; create secrets before deploying the overlay. Four namespaces are templates, not a requirement to launch them all. Ensure storage class and sufficient memory. Images/credential compatibility and seed data must pass the tests described in [security](security.md).

Delete only the intended test namespace when done (this deletes all namespaced workloads and may delete PVC data):

```bash
kubectl config current-context
kubectl delete namespace roboshop-dev
```

If using Argo CD, delete the Application first so it cannot recreate workloads. Check the PVC/PV reclaim policy before deleting anything.

## 2. Argo CD GitOps (local or EKS)

Install a reviewed release (v3.2.4 installation manifest is pinned here; check release notes/security requirements for your cluster before exposing it).

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.2.4/manifests/install.yaml
kubectl -n argocd rollout status deployment/argocd-server --timeout=300s
bash scripts/create-secrets.sh roboshop-dev
kubectl apply -f k8s/argocd/project.yaml
kubectl apply -f k8s/argocd/roboshop-dev.yaml
kubectl -n argocd get applications
kubectl -n argocd port-forward svc/argocd-server 8443:443
```

Use the bootstrap admin credential from the cluster privately, change it, and never publish it. Use `https://localhost:8443` (local self-signed certificate). The Applications target this repository's main branch; on a PR/test fork explicitly change targetRevision/repoURL for a non-main demonstration. Do not apply all environments automatically. After creating another environment's credentials, apply its Application and sync manually using the Argo CD UI/CLI. Verify `Synced` and `Healthy`, then run the smoke/checkout tests. Private EKS nodes can pull same-account ECR using the managed node role; local clusters need an externally configured ECR pull secret (short-lived) or public source images.

## 3. Optional AWS EKS

AWS charges may include the EKS control plane, NAT gateway, EC2, EBS, IPv4, ALB, RDS, ECR storage, Secrets Manager, S3 and data transfer. A budget alert does not cap bills. Do not apply if you cannot accept these charges. No domain is required for the core cluster.

### State and prerequisites

Use your own AWS account/role, not trainer IDs. Confirm caller/region and supported cluster/node versions.

```bash
export AWS_REGION=us-east-1
export PROJECT=roboshop ENVIRONMENT=dev
export STATE_BUCKET="your-unique-owned-bucket"
aws sts get-caller-identity
aws eks describe-cluster-versions --region "$AWS_REGION"
bash scripts/bootstrap-state.sh  # creates/configures the bucket; explicit opt-in
```

**Existing state warning:** this refactor changes backend keys, IAM/cluster naming and other resources compared with earlier lab versions. If you already have infrastructure, back up state, identify earlier keys, migrate with reviewed Terraform state operations/imports and inspect every plan. Do not recreate resources under new keys blindly.

### Core stack order

For each stack below, initialize/plan first, review all resource changes, then intentionally apply (never use auto-approve):

```bash
bash scripts/terraform-stack.sh plan 00-vpc
bash scripts/terraform-stack.sh apply 00-vpc
```

| Order | Stack | Role |
|---:|---|---|
| 1 | 00-vpc | VPC, subnets, NAT, SSM parameters |
| 2 | 10-sg | Security groups |
| 3 | 20-sg-rules | Network access rules |
| 4 (optional) | 21-cicd-tools | ECR (needed for release); opt in to private Jenkins with TF_VAR_enable_jenkins |
| 5 | 30-eks | Private cluster, managed nodes, VPC CNI/network policies, EBS CSI |
| 6 | 40-bastion | Private SSM bastion and scoped access roles |
| 7 | 50-access-entries | Bastion admin for bootstrap; runner namespace view |
| 8 (optional) | 51-acm | Owned domain certificate |
| 9 (optional) | 60-frontend-alb | HTTPS ALB and DNS record |
| 10 (optional) | 70-rds | Separate encrypted managed MySQL variant |

The optional domain and RDS layers are never prerequisites for core EKS. On suitable private-connected/SSM bastion, install kubectl/Helm using their official instructions; set AWS region and execute:

```bash
aws eks update-kubeconfig --name roboshop-dev --region us-east-1
kubectl get nodes
kubectl get pods -n kube-system
kubectl get storageclass
```

If another default StorageClass exists, choose a single intended default explicitly. For a fresh lab using EBS CSI, apply `k8s/eks-storageclass.yaml`. It provisions billable encrypted gp3 volumes with Delete reclaim policy. Access the private application from a machine that can reach the API using port-forward; for remote browsing, use SSM port forwarding to the bastion's locally forwarded port (never expose kubectl proxy publicly).

### Optional public domain path

Only use an authoritative public Route 53 zone you control. Set both domain and zone variables for ACM and ALB, and enable `TF_VAR_enable_alb_controller=true` in the EKS stack before creating its optional controller IAM role/policy. The policy is pinned to the chart/controller version v2.13.4. On a private-connected admin host:

```bash
# Get role ARN from the 30-eks Terraform output, then:
export ALB_ROLE_ARN="role-arn-from-output"
export VPC_ID="vpc-id-from-00-vpc-output"
kubectl -n kube-system create serviceaccount aws-load-balancer-controller
kubectl -n kube-system annotate serviceaccount aws-load-balancer-controller \
  eks.amazonaws.com/role-arn="$ALB_ROLE_ARN"
helm repo add eks https://aws.github.io/eks-charts
helm repo update
helm search repo eks/aws-load-balancer-controller --versions
# Choose the chart version whose APP VERSION is v2.13.4:
export ALB_CHART_VERSION="matching-reviewed-chart-version"
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  --namespace kube-system --version "$ALB_CHART_VERSION" \
  --set clusterName=roboshop-dev --set region="$AWS_REGION" --set vpcId="$VPC_ID" \
  --set serviceAccount.create=false --set serviceAccount.name=aws-load-balancer-controller
kubectl -n kube-system rollout status deployment/aws-load-balancer-controller --timeout=300s
```

Plan/apply ACM and ALB only with your correct DNS values. Render the binding via `bash scripts/bind-frontend.sh > /tmp/roboshop-tgb.yaml`; review the ARN, namespace and current context, then `kubectl apply -f /tmp/roboshop-tgb.yaml`. Verify target health and DNS/certificate. The binding is optional cloud-specific state outside the local Argo CD base and must be removed before ALB teardown. Do not publish the trainer's domain or an account-specific ARN in Git.

### Optional RDS

Apply only to explore managed database infrastructure. The master password is managed through Secrets Manager. The default MySQL workload is separate. To use RDS, initialize the required cities schema, create a least-privilege Shipping database user, configure the Shipping image for that credential contract and set DB_HOST to the actual endpoint. Test before removing the in-cluster database. Never use the RDS admin account as the application user.

## 4. Cleanup

1. Preserve required logs, image digests and evidence; back up data if needed.
2. Remove the optional TargetGroupBinding and wait for deregistration. Remove Argo CD Applications, then lab namespaces and their deliberate PVCs. Verify volumes/snapshots and load balancers.
3. Remove optional controllers/CRDs only after dependent objects are gone.
4. Review `terraform plan -destroy` for each actually applied stack; destroy in reverse order: 70 → 60 → 51 → 50 → 40 → 30 → 21 → 20 → 10 → 00 (skip unused stacks). Example: `bash scripts/terraform-stack.sh plan 60-frontend-alb -destroy`, then `bash scripts/terraform-stack.sh destroy 60-frontend-alb`.
5. ECR does not force-delete tagged images. Remove images only after explicitly confirming they are no longer needed for deployment or rollback.
6. Keep encrypted/versioned remote state until all resources are confirmed removed; remove state bucket manually only with explicit approval and backups.
7. Verify AWS Billing and resource inventory in the region. Terraform destroy can fail; do not assume costs stopped.
