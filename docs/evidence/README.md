# Verification evidence (capture from real executions)

This directory records actual checks, with no fabricated screenshots or deployment assertions. Add redacted runtime evidence only after running a check. Link the matching commit/run IDs and date.

| Evidence | Capture | Status |
|---|---|---|
| Terraform | formatting, backend-disabled init and validate for all ten stacks | [10/10 jobs passed (16 Dec 2026)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777193336) |
| Kubernetes | offline contract checks, Kustomize rendering and schemas for four overlays | [Passed (16 Dec 2026)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777193391); running workload proof pending |
| Jenkins | source commit, JUnit, build logs, image ID | [Real Jenkins execution (both builds blocked; see logs)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49779826534) |
| Security | Trivy secret gate and non-blocking IaC findings artifact | [Workflow passed (16 Dec 2026)](https://github.com/dhanushgs7/roboshop-platform/actions/runs/49777193525); IaC findings require review, image scan pending |
| ECR | repository + immutable image digest | Pending explicit publish |
| GitOps | release PR, Argo CD Synced/Healthy commit and history | Pending runtime |
| App | frontend, seeded catalogue, cart, test checkout and queue/dispatch | Pending runtime |
| Rollback | revert deployment digest and verify prior version | Pending runtime |
| Cleanup | deletion results and no unintended cloud resources | Pending any intended deployment |

An offline check does not establish AWS, Docker, Jenkins or Kubernetes runtime health. Do not claim a production-ready system or successful deployment without actual supporting evidence.

The first three workflow links above correspond to commit `a8ab5c98` on the portfolio-readiness PR branch. Subsequent revisions should be assessed using their own checks. Provider locks were captured from actual CI Terraform init output and added to Git.

## Runtime-readiness follow-up

The [follow-up PR](https://github.com/dhanushgs7/roboshop-platform/pull/2) contains a disposable kind/Argo CD cluster workflow and disposable Jenkins controller workflow. The first runtime test found the unavailable Dispatch image; the second confirmed the ten public image pulls and exposed a multi-platform import issue with kind. Both are addressed in subsequent commits. The first real Jenkins execution reached its actual stages and correctly blocked release: Catalogue lacked exported default parameters, while Dispatch passed its five tests and built, but had 60 HIGH findings in the Debian base image. These are not green-check evidence. See the PR checks for the latest run results.
