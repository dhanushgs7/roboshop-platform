# Troubleshooting

| Symptom | Check |
|---|---|
| Terraform init fails | correct provider/module versions, connectivity; use init -backend=false in CI; verify owned bucket/key for AWS deployment |
| Terraform data source not found | apply dependencies in order; match project/environment/region and SSM parameter keys |
| EKS API unreachable | private endpoint; use SSM bastion/private-connected host, verify DNS/security groups and EKS access entry |
| Pods Pending | inspect events/node capacity/PVC/default StorageClass; EKS requires EBS CSI and IRSA |
| ImagePullBackOff | image tag/digest availability, correct ECR role or local pull credentials |
| CreateContainerConfigError | create the expected mysql-credentials/rabbitmq-credentials Secrets in that namespace |
| CrashLoopBackOff | inspect pod events and logs; check upstream image contract, storage initialization, health endpoint and credentials |
| Catalogue empty/HTTP 500 | MongoDB seed process and catalogue connection; test the products API |
| Checkout/dispatch fails | verify Cart/Shipping/Payment endpoints, DB user/schema/password, RabbitMQ credentials and actual order consumption; rebuild an incompatible upstream image securely |
| Argo CD OutOfSync | review the Git commit and Application source/namespace; avoid competing direct kubectl edits |
| ALB unhealthy | owned DNS/ACM validation, controller IRSA, correct TGB ARN, security group rules, target IP health |
| Jenkins push fails | confirm explicit publish, ECR repo exists, role permissions, immutable tag not already used and scan success |

Useful read-only commands:

```bash
kubectl -n roboshop-dev get pods,svc,pvc
kubectl -n roboshop-dev get events --sort-by=.lastTimestamp
kubectl -n roboshop-dev describe pod <pod>
kubectl -n roboshop-dev logs deployment/catalogue --tail=100
kubectl -n argocd get applications
```

Avoid dumping Secret values or sharing raw logs that may contain identifiers or credentials.
