# Architecture and design decisions

## Service dependencies

| Workload | Responsibility | Dependencies |
|---|---|---|
| Frontend | Nginx static UI and reverse proxy | Catalogue, User, Cart, Shipping, Payment |
| Catalogue | Product APIs | MongoDB |
| User | Customer APIs | MongoDB, Redis |
| Cart | Shopping cart | Redis, Catalogue |
| Shipping | Shipping calculation | MySQL, Cart |
| Payment | Demo checkout | Cart, User, RabbitMQ |
| Dispatch | Asynchronous order worker | RabbitMQ |
| MongoDB | Product/user documents | Persistent volume |
| MySQL | Shipping/cities database | Persistent volume |
| Redis | Cache/cart state | Persistent volume |
| RabbitMQ | Order queue | Persistent volume |

The base follows the trainer's published service environment-variable contracts where available. Shared Kustomize overlays prevent missing Catalogue manifests and allow an immutable image digest to be promoted from Dev to SIT, UAT and Prod. Prod is a namespace label, not a production-quality availability guarantee: stateful components remain single-replica with RWO volumes; stateless components use two replicas. Node group blue/green options are infrastructure configuration, not a demonstrated zero-downtime upgrade.

## Infrastructure

The VPC module creates public/private/database subnets and a NAT gateway; database subnets are isolated and automatic public IP assignment is disabled; EKS nodes and the SSM bastion are private. The cluster API is private. EKS has VPC CNI, CoreDNS, kube-proxy, metrics and EBS CSI configuration; EBS uses dedicated IRSA. The ECR repositories are immutable and scan on push. A private Jenkins host is optional; the source build may also run on a trusted local agent.

The optional domain path is Route 53 → HTTPS ALB → TargetGroupBinding → frontend pods on unprivileged port 8080 (Service port 80, HTTPS listener 443). The ALB controller must be installed with its dedicated IAM role before creating the binding. Local port-forward is the default demonstration. RDS is a separate optional learning variant, not wired to the default Shipping pod; its schema, application database user and connectivity require separate integration.

## Delivery and rollback

1. GitHub Actions validates Terraform and the four rendered overlays, and reports secret/IaC findings without AWS credentials.
2. Jenkins checks out an exact catalogue source commit, runs its actual Jest tests, builds from the resolved dependency lock, and runs a blocking Trivy scan. The original local Dispatch worker also has a source-build and unit-test path; other images are imported/scanned, not falsely described as source-built.
3. With explicit publish enabled, Jenkins pushes an immutable ECR tag and resolves the registry digest.
4. The release branch updates the Dev Kustomize overlay. Review and merge via PR; the Dev Argo CD app automatically reconciles.
5. After testing Dev, use the same digest for sequential SIT, UAT and Prod promotion. Those apps are manually synchronized after review.
6. Roll back by reverting the manifest commit and synchronizing Argo CD. Do not roll back only by editing a running Deployment: Git remains desired state. Retain referenced ECR digests for rollback. Data/schema migrations and volume restore require their own rollback plan.

## Trade-offs

- Separate Terraform state stacks and SSM outputs expose dependencies; no single root or automated apply is used.
- Spot nodes reduce practice cost but can be interrupted. The fixed-size learning cluster is not HA or automatically scaled.
- The frontend alone receives ingress from outside namespace pods. NetworkPolicies rely on the CNI enforcing them. Egress remains open for DNS and external dependencies in this lab.
- No real production payments, observability stack, HPA, backups/restore drill or SLO claims.
