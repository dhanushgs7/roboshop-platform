# Verification evidence (capture from real executions)

This directory intentionally contains no fabricated screenshots or deployment assertions. Add redacted evidence only after actually running a check. Link the matching commit/run IDs and date.

| Evidence | Capture | Status |
|---|---|---|
| Terraform | successful validation jobs for all ten stacks, reviewed plan if AWS used | Pending live CI |
| Kubernetes | rendered overlays, schema output, eleven workload statuses | Offline contract checks; rendered/runtime proof pending |
| Jenkins | source commit, JUnit, build logs, image ID | Pending actual Jenkins execution |
| Security | Trivy report; review findings | Pending scanner execution |
| ECR | repository + immutable image digest | Pending explicit publish |
| GitOps | release PR, Argo CD Synced/Healthy commit and history | Pending runtime |
| App | frontend, seeded catalogue, cart, test checkout and queue/dispatch | Pending runtime |
| Rollback | revert deployment digest and verify prior version | Pending runtime |
| Cleanup | deletion results and no unintended cloud resources | Pending any intended deployment |

An offline check does not establish AWS, Docker, Jenkins or Kubernetes runtime health. Do not claim a production-ready system or successful deployment without actual supporting evidence.
