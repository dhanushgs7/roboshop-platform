# Security and reliability boundaries

## Configured protections

- No credential values in the current manifests; referenced Kubernetes Secrets are created outside Git. Local Secrets are not an external secret manager or proof of encrypted cluster storage. Restrict RBAC and integrate a proper secret backend for real environments.
- Private control plane, private nodes and SSM administration. Only optional public ALB ports 80 (redirect) and 443 are open to all; no public SSH/Jenkins/SonarQube ports.
- Separate least-privilege ECR publishing role; Jenkins does not deploy to EKS. ECR immutable tags, registry scanning and Trivy pre-publish HIGH/CRITICAL gate.
- EKS creator/bastion admin access is intentionally privileged for bootstrap; restrict and remove it for real production, use namespace RBAC for routine administration.
- State bucket encryption, public-access block, versioning and S3 native lockfile. Use restricted bucket/key-specific IAM; Terraform state may contain sensitive values.
- Dedicated EBS CSI IRSA, encrypted EBS storage, immutable release digests, no default service-account token mounted on app pods.
- MySQL, MongoDB, Redis and RabbitMQ have PVCs and single replicas. Readiness/liveness/startup probes, resource requests and limits are initial lab settings, not load-tested values. Dispatch is a worker with a readiness marker after connecting to its queue; queue consumption must still be tested.
- Namespace-local ingress policies limit backend/data-tier access; frontend is the entry point. Default-deny ingress is enforced only with a compatible CNI. Internal traffic is not mTLS and egress is not restricted in this lab.

## Important upstream image limitations

The trainer's published deployment examples and catalogue source were used to align tags and environment variables. Ten public image references were pulled successfully; the nine still-used public base images are pinned to their observed digests. A successful pull does not prove the service interfaces, seed data or checkout flow. The prior Dispatch image failed a real Docker pull; the local image is now built from the original worker under services/dispatch and loaded into kind or released to ECR. The trainer Shipping image did not start in the credential-backed runtime test. A build of the pinned Apache-2.0 upstream Java Shipping source now replaces its hardcoded database account with environment-backed credentials and requires TLS for the JDBC connection (lab certificates are not identity-verified); the initial corrected build passed checkout at commit `463710b`. The inherited Spring Boot 2.3.3/Java 8 stack was blocked by Trivy (14 CRITICAL and 65 HIGH). The next build uses Spring Boot 4.2.0 and Java 21, the managed JDBC driver and Jakarta JPA, removes unused tracing/actuator and memory-exhaustion demo endpoints, and uses the JDK HTTP client with request timeouts. The updated build must independently pass the real checkout and security gates. Shipping uses DB_HOST/DB_USER/DB_PASSWORD and Payment/Dispatch receive AMQP_HOST/AMQP_USER/AMQP_PASS from external Secrets; the local Dispatch worker explicitly requires these. Payment is configured to use the local frontend health endpoint as its demo gateway. Some upstream Robot Shop versions hardcode an application database user/password or RabbitMQ defaults; not all published images necessarily honor the injectable fields. If compatibility tests fail, rebuild the affected source to accept secret-backed credentials rather than reverting to public default/guest/root credentials. This is a required runtime gate, not a claim of a complete secure checkout.

The database images may contain upstream initialization scripts and inherited default accounts. Verify initialization and privileges, rotate credentials inside the database before updating Kubernetes Secrets, and do not use these training images with real data/payment traffic. MongoDB and Redis remain unauthenticated inside the isolated lab namespace; real deployment requires authentication, transport encryption, backups and recovery tests. Static Trivy reports may flag upstream and lab design risks; review them. The Jenkins scan fails on HIGH/CRITICAL image findings rather than claiming the images are clean.

## Historical credential exposure

Credentials and account-specific identifiers existed in earlier commits. Removing them from the current tree does not remove them from Git history. Rotate all values that were ever used, invalidate old access tokens if applicable, and evaluate a consensual history rewrite separately if required. Never publish screenshots containing credentials, account details or tokens.

## Evidence that is still required

Real image scan results, a full Terraform validation/plan, local or cloud runtime tests and a complete checkout/dispatch verification. This is a learning project, not a security or compliance certification.

The local networking modules eliminate automatic public-IP assignment and all-port internet egress; selected build/admin/node groups retain outbound HTTPS for AWS, registries and packages. Pods use RuntimeDefault seccomp; Dispatch is non-root with read-only root and a dedicated temporary volume. Legacy upstream images still require image-specific root/filesystem testing before enforcing those settings. The optional public ALB deliberately remains internet-facing and drops invalid headers; its backend only reaches frontend pods on port 8080.

The 16 December comparison of [original report](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777749581) and [networking-hardening report](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49779263775) recorded 12 → 7 critical and 26 → 11 high findings. Remaining findings: seven outbound-HTTPS rules, ten legacy writable root filesystems and one deliberately public ALB. These are non-blocking review items, not suppressed findings.
