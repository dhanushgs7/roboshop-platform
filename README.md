# RoboShop Platform

**Infrastructure as code, container delivery, and GitOps for an 11-workload e-commerce learning application.**

[![Terraform validation](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/terraform-ci.yaml/badge.svg)](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/terraform-ci.yaml)
[![Kubernetes and repository contracts](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/kubernetes-ci.yaml/badge.svg)](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/kubernetes-ci.yaml)
[![Repository security](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/security-ci.yaml/badge.svg)](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/security-ci.yaml)

## Project scope

RoboShop demonstrates the platform side of an e-commerce microservice application: modular AWS provisioning, Kubernetes service discovery and storage, source testing and image scanning in Jenkins, immutable images in ECR, and declarative Argo CD deployment. Most application images and catalogue source originate upstream; the public image references are pinned to registry digests observed in CI, not floating tags. This repository adds a small original Dispatch order consumer, a credential-compatible, modernized build of the upstream Java Shipping service, infrastructure and delivery configuration. It is not the original implementation of the upstream application.

**Status:** learning/development platform. Repository formatting, all ten Terraform validations, four Kubernetes overlay schema validations and the repository secret gate have run successfully (see evidence); live AWS provisioning, a successful Jenkins release, Argo CD synchronization, and an end-to-end checkout must be demonstrated before claiming a verified production deployment. See [evidence](docs/evidence/README.md) and [known limitations](docs/security.md). The local path requires neither AWS credentials nor a domain.

## Architecture

```mermaid
flowchart TD
  U[Browser] --> Local[Local port-forward]
  U -. optional owned domain .-> DNS[Route 53 + ACM]
  subgraph AWS["AWS VPC (optional cloud deployment)"]
    subgraph PUB["Public subnets"]
      ALB[HTTPS ALB]
    end
    subgraph PRIV["Private subnets"]
      B[SSM bastion]
      J[Optional Jenkins build host]
      subgraph EKS["Private EKS cluster / namespace"]
        F[Frontend]
        C[Catalogue]
        US[User]
        CA[Cart]
        S[Shipping]
        P[Payment]
        D[Dispatch]
        M[(MongoDB)]
        MY[(MySQL)]
        R[(Redis)]
        Q[(RabbitMQ)]
        F --> C & US & CA & S & P
        C --> M
        US --> M & R
        CA --> C & R
        S --> MY & CA
        P --> CA & US & Q
        Q --> D
      end
    end
    subgraph DB["Database subnets"]
      RDS[(Optional RDS MySQL)]
    end
    ALB -. TargetGroupBinding .-> F
    B -. private API .-> EKS
    RDS -. separate variant, not wired .-> S
  end
  Local --> F
  DNS -.-> ALB
```

The same Kubernetes base can run in a local cluster. The EKS networking and optional domain path apply only to a deliberately provisioned AWS demonstration.

```mermaid
flowchart LR
  SRC[Pinned application source] --> CI[Jenkins: tests + build]
  CI --> SCAN[Trivy security gate]
  SCAN -->|approved publish| ECR[Amazon ECR image digest]
  ECR --> CHANGE[Release branch / manifest PR]
  CHANGE -->|review and merge| GIT[Main: desired state]
  GIT --> ARGO[Argo CD]
  ARGO --> K8S[EKS or local Kubernetes]
  GIT --> GHA[GitHub Actions: IaC, manifests, security]
```

Jenkins does not need Kubernetes write access. Dev automatically reconciles after merge; SIT, UAT and Prod are explicit promotions. The same image digest is promoted, not rebuilt. See the [architecture and delivery decisions](docs/architecture.md).

## Technology

| Layer | Tools |
|---|---|
| AWS | VPC, EC2, EKS, IAM, ECR, S3 state, SSM; optional ALB, ACM, Route 53, RDS |
| Infrastructure | Terraform, locally hardened trainer-style VPC/SG modules, pinned EKS module, remote state locking |
| Application | Frontend, Catalogue, User, Cart, Shipping, Payment, Dispatch, MongoDB, MySQL, Redis, RabbitMQ |
| Kubernetes | Deployments, ClusterIP Services, ConfigMaps, externally created Secrets, PVCs, NetworkPolicies, Kustomize |
| Delivery | GitHub Actions validation, Jenkins, Docker, Trivy, Argo CD |

## Quick start: no cloud or domain required

Use WSL/Linux, Docker Engine (or Docker Desktop), **kind**, `kubectl`, Python 3 and Bash. Reserve sufficient memory/CPU for 11 workloads. The default kind CNI does not enforce NetworkPolicies; use an appropriate CNI to test policy enforcement.

```bash
git clone https://github.com/dhanushgs7/roboshop-platform.git
cd roboshop-platform
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-dev.txt
bash scripts/validate.sh

kind create cluster --name roboshop-local
kubectl config current-context  # should be kind-roboshop-local
kubectl get storageclass
bash scripts/preload-kind-images.sh roboshop-local
bash scripts/create-secrets.sh roboshop-dev
kubectl apply -k k8s/argocd-manifests/roboshop-dev
bash scripts/verify-workloads.sh roboshop-dev
kubectl -n roboshop-dev port-forward svc/frontend 8080:80
```

Open **http://localhost:8080**. The credential script prompts for credentials; confirm the Shipping/Payment image credential contracts and inspect the [compatibility limitations](docs/security.md) before expecting a complete purchase flow. Imported images are learning images, not proven secure images. A passing manifest check is not a passing application test.

Do not run the direct local apply and Argo CD as competing deployment owners. To demonstrate GitOps instead, follow the [deployment guide](docs/deployment-guide.md).

## Repository layout

```text
.github/workflows/                Terraform, Kubernetes, runtime, Jenkins and security checks
cicd/jenkins/                     Jenkins pipeline, build Dockerfile and smoke controller
k8s/k8-roboshop/                  Shared 11-workload Kustomize base
k8s/argocd-manifests/             Dev, SIT, UAT, Prod overlays
k8s/argocd/                       AppProject and four Argo CD Applications
k8s/eks-storageclass.yaml          Optional EKS encrypted gp3 storage class
terraform/roboshop-infra-eks-dev/  Independently initialized AWS stacks
services/dispatch/                Original order worker, Dockerfile and tests
services/shipping/                Upstream Java build and modernization patch
scripts/                          Validation, state bootstrap, secrets, promotion and checks
docs/                             Architecture, deployment, security, troubleshooting and evidence
```

## AWS provisioning (explicit opt-in)

The stacks are independent root modules linked by SSM parameters. Apply in dependency order only after reading [deployment guide](docs/deployment-guide.md) and [values to change](VALUES-TO-CHANGE.md). The state bucket, domain, Route 53 zone and target group are not hardcoded. If a previous lab environment exists, migrate its Terraform state explicitly; **do not initialize new keys and apply against it blindly.** No AWS deployment is required for portfolio review.

## Verification and evidence

- [GitHub Actions](https://github.com/dhanushgs7/roboshop-platform/actions): actual run status, not assumed success.
- `bash scripts/validate.sh`: offline contracts and promotion tests; render/validate when CLI tools are available.
- `bash scripts/verify-workloads.sh roboshop-dev`: rollout status and frontend/catalogue HTTP smoke test on a running deployment.
- [Disposable kind/Argo CD runtime check](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/runtime-ci.yaml) and [actual Jenkins smoke check](https://github.com/dhanushgs7/roboshop-platform/actions/workflows/jenkins-smoke.yaml): no AWS resources are provisioned.
- [Jenkins setup and release procedure](cicd/jenkins/README.md).
- [Evidence checklist](docs/evidence/README.md): capture genuine output; no screenshots are included unless collected during a real run.

## Credits and contribution

The infrastructure layout and application manifests are adapted from the [DAWS-90s RoboShop training repositories](https://github.com/daws-90s/k8-roboshop), with the topology of the pinned trainer [VPC](https://github.com/daws-90s/terraform-aws-vpc) and [security group](https://github.com/daws-90s/terraform-aws-sg) modules and the [Catalogue service](https://github.com/daws-90s/catalogue). RoboShop derives from [Instana Robot Shop](https://github.com/instana/robot-shop). The AWS Load Balancer Controller policy is from its [v2.13.4 release](https://github.com/kubernetes-sigs/aws-load-balancer-controller/blob/v2.13.4/docs/install/iam_policy.json).

This portfolio repository focuses on orchestration, infrastructure, delivery and documentation; it does not claim original authorship of third-party services or trainer modules. Refer to upstream licensing and terms for reuse. Review the commit history for the exact platform changes.
