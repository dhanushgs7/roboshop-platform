# Jenkins release pipeline

Create a Pipeline job from SCM pointing to this repository, Script Path `cicd/jenkins/Jenkinsfile`. Use a trusted Linux build agent labeled `docker`, with Docker Engine/CLI, Git, AWS CLI v2, Java-compatible Jenkins agent, Trivy, Python 3 and `pip install -r requirements-dev.txt`. Jenkins requires Pipeline, Git, Credentials Binding and JUnit plugins. Docker access is effectively host-root access; use an isolated lab agent and restrict who can start/change jobs. Do not expose the Jenkins UI publicly.

The optional Terraform private host installs Docker/Git/Java/Python via user data; it does not install/start Jenkins itself. Install a reviewed Jenkins LTS controller and configure a trusted agent following [official Jenkins installation guidance](https://www.jenkins.io/doc/book/installing/). Use a local Jenkins setup over WSL or SSM port forwarding for AWS. Do not grant Jenkins a cluster administrator role. For local builds, AWS is unnecessary when publishing is disabled.

## Release modes

- **Build** (default): pins the trainer Catalogue service commit, applies a reviewable security patch (remove legacy Instana APM and upgrade the MongoDB driver), executes its Jest unit tests, builds using its resolved npm lock and the platform Dockerfile, saves JUnit, dependency lock, image ID and Trivy JSON. Upstream has no committed lock; this pipeline archives the generated one, so independent rebuilds are not guaranteed byte-identical.
- **Import**: resolves the image from the selected service manifest, not a free-form image input. Publishing requires an explicit verified upstream digest; the job records the source image digest and scans it. It does not claim unit tests or source builds for other services. Verify service/image correspondence. Dispatch and Shipping must use build mode. Shipping builds pinned Apache-2.0 upstream Java source with a reviewed Java 21/Spring Boot 4.2.0 modernization patch and environment-backed JDBC TLS credentials. The patch adds distance and cart HTTP unit tests; the disposable checkout test also remains required before release. Extend the service-specific test/build contract before enabling further source builds.
- The repository also includes a loopback-only disposable Jenkins controller CI job. It uses no AWS credentials, exercises the actual Jenkinsfile for Catalogue, Dispatch and Shipping, and archives the result; its run must succeed before claiming Jenkins execution proof.
- Both modes fail the release on HIGH/CRITICAL image vulnerabilities. Fix or rebuild vulnerable dependencies; do not weaken the security gate to obtain a green screenshot.
- **PUBLISH_IMAGE=false** is no ECR upload. Enable only after creating ECR repositories with 21-cicd-tools and granting the agent limited ECR permissions using its AWS role or other short-lived credentials.
- **PUBLISH_GITOPS_BRANCH=true** requires a scoped GitHub write credential (`github-gitops`) and manual Jenkins approval. The job pushes a new release branch, never the main branch, then a human opens/reviews/merges the PR. Argo CD watches main and handles deployment. The image digest and proposed manifest patch are archived. Jenkins cannot directly deploy with kubectl.

## Promotion and rollback

After a successful Dev sync and functional test:

```bash
python3 scripts/promote-image.py --from dev --environment sit --service catalogue
git diff
# Commit reviewed changes on a promotion branch and merge through PR.
# Sync SIT manually after merge and test; repeat SIT -> UAT -> Prod.
```

Review changes through PR, use the exact existing digest, and only promote after validation. For rollback, revert the Git commit so Argo CD reconciles to the previous image digest. Never publish registry credentials or unredacted artifacts.

The security gate in the real first successful Catalogue test/build run blocked the release on vulnerable image and dependency packages. The hardening patch is scoped to the pinned upstream source; it deliberately removes inherited tracing instrumentation rather than claiming an observability feature. Node 24, upgraded Alpine packages and removal of build-only npm/corepack from the final runtime image reduce the attack surface. The patched driver also requires a live MongoDB compatibility test; Jest mocks the database.
