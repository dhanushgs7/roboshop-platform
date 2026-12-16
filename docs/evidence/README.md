# Verification evidence (capture from real executions)

This directory records actual checks, with no fabricated screenshots or deployment assertions. Add redacted runtime evidence only after running a check. Link the matching commit/run IDs and date.

| Evidence | Capture | Status |
|---|---|---|
| Terraform | formatting, backend-disabled init and validate for all ten stacks | [10/10 jobs passed (16 Dec 2026)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777193336) |
| Kubernetes | offline contract checks, Kustomize rendering and schemas for four overlays | [Passed (16 Dec 2026)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777193391); [Running workload proof](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782839357) at `463710b` |
| Jenkins | source commit, JUnit, build logs, image ID | [Real Jenkins execution: Catalogue and Dispatch passed; Shipping blocked by scan](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782839162) |
| Security | Trivy secret gate and non-blocking IaC findings artifact | [Workflow passed (16 Dec 2026)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777193525); IaC findings require review, image scan pending |
| ECR | repository + immutable image digest | Pending explicit publish |
| GitOps | Argo CD Synced/Healthy commit and self-healing | [Passed on disposable kind at `463710b`](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782839357) |
| App | frontend, seeded catalogue, cart, test checkout and queue/dispatch | [Passed on disposable kind at `463710b`](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782839357) |
| Rollback | revert deployment digest and verify prior version | Pending runtime |
| Cleanup | deletion results and no unintended cloud resources | Pending any intended deployment |

An offline check does not establish AWS, Docker, Jenkins or Kubernetes runtime health. Do not claim a production-ready system or successful deployment without actual supporting evidence.

The first three workflow links above correspond to commit `a8ab5c98` on the portfolio-readiness PR branch. Subsequent revisions should be assessed using their own checks. Provider locks were captured from actual CI Terraform init output and added to Git.

## Runtime-readiness follow-up

The [follow-up PR](https://github.com/dhanushgs7/roboshop-platform/pull/2) contains a disposable kind/Argo CD cluster workflow and disposable Jenkins controller workflow. The first runtime test found the unavailable Dispatch image; the second confirmed the ten public image pulls and exposed a multi-platform import issue with kind. Both are addressed in subsequent commits. The first real Jenkins execution reached its actual stages and correctly blocked release: Catalogue lacked exported default parameters, while Dispatch passed its five tests and built, but had 60 HIGH findings in the Debian base image. These are not green-check evidence. See the PR checks for the latest run results.

The [third disposable-cluster run](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49779826535) reached **Argo CD Synced**, all four PVCs Bound and nine of eleven deployments Available. Frontend was CrashLoopBackOff, Shipping failed its startup probe: no completed purchase or Healthy claim. The [next Jenkins run](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49780380880) passed 17 Catalogue tests and built the image, but blocked on 71 HIGH / 4 CRITICAL findings; Dispatch passed its five unit tests, Docker build and HIGH/CRITICAL gate with zero findings. The [secret control run](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49780624864) verified both the repository scan and a temporary synthetic positive-control fixture.

The [redacted diagnostic run](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49781523465) identified frontend port-80 permission denial and Shipping MySQL public-key retrieval rejection. Corrective changes use an unprivileged pod port, keep the Service port unchanged, align the network policy and optional ALB rules, and require TLS on the rebuilt Shipping JDBC connection. The [real Shipping Jenkins build](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782035587) compiled the Java source but correctly blocked release on 65 HIGH and 14 CRITICAL findings in the inherited Java/base-image stack. Dispatch passed again; Catalogue’s remaining obsolete Instana mock caused five tests to fail after removing the dependency, so that mock was removed while retaining all 17 test assertions. Do not merge until refreshed results prove the fixes.

At commit `463710b`, the [runtime/GitOps test](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782839357) passed: all eleven deployments became Available, the application was Synced/Healthy, a synthetic checkout created an order, Dispatch consumed it, and Argo CD self-healed a scaled deployment. The [Jenkins execution](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49782839162) passed Catalogue (17 tests, image build and HIGH/CRITICAL gate) and Dispatch (5 tests, image build and gate), while Shipping built but the same gate blocked 14 CRITICAL and 65 HIGH findings. This revision modernizes the pinned Shipping source to Java 21/Spring Boot 4.2.0 and adds unit tests, rather than suppressing those findings. Its fresh test outcomes must be checked before merge.
