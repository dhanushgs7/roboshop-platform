#!/usr/bin/env bash
# Restricted to an ephemeral CI runner. Docker access is host-root equivalent.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true ]] || { echo "Run only on a disposable GitHub Actions runner"; exit 2; }
[[ "${REVISION:-}" =~ ^[a-f0-9]{40}$ ]] || exit 2
mkdir -p jenkins-evidence
home="$(mktemp -d)"
container="roboshop-jenkins-smoke"
cleanup() {
  docker logs "$container" > jenkins-evidence/controller.txt 2>&1 || true
  docker rm -f "$container" >/dev/null 2>&1 || true
  sudo rm -rf "$home"
}
trap cleanup EXIT
mkdir -p "$home/init.groovy.d"
cp cicd/jenkins/smoke-init.groovy "$home/init.groovy.d/"
docker build --pull -t roboshop-jenkins-smoke -f cicd/jenkins/smoke.Dockerfile cicd/jenkins
docker image inspect roboshop-jenkins-smoke --format '{{.Id}}' > jenkins-evidence/controller-image.txt
docker run -d --name "$container" --user root \
  --env JENKINS_HOME="$home" --env REVISION --env JAVA_OPTS=-Djenkins.install.runSetupWizard=false \
  -v "$home:$home" -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$(command -v docker):/usr/local/bin/docker:ro" \
  -v "$(command -v trivy):/usr/local/bin/trivy:ro" \
  -p 127.0.0.1:18090:8080 roboshop-jenkins-smoke
url=http://127.0.0.1:18090/job/roboshop-release-smoke
for _ in {1..120}; do
  if curl -fsS --max-time 3 "$url/api/json" >/dev/null 2>&1; then break; fi
  sleep 2
done
curl -fsS "$url/api/json" >/dev/null
curl -fsS -X POST "$url/build" >/dev/null
wait_build() {
  local number="$1" result=""
  for _ in {1..240}; do
    result="$(curl -fsS --max-time 5 "$url/$number/api/json" 2>/dev/null | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("result") or "")' 2>/dev/null || true)"
    [[ -z "$result" ]] || break
    sleep 3
  done
  curl -fsS "$url/$number/consoleText" | tee "jenkins-evidence/build-$number.txt"
  curl -fsS "$url/$number/api/json?tree=number,result,building,duration" > "jenkins-evidence/build-$number.json"
  # Archive the actual pipeline artifacts, even when Trivy correctly blocks a build.
  mkdir -p "jenkins-evidence/build-$number"
  for artifact in trivy.json package-lock.json junit.xml local-image-id.txt source-commit.txt catalogue-security.patch catalogue-package.patch shipping-modernization.patch; do
    curl -fsS "$url/$number/artifact/release/$artifact" -o "jenkins-evidence/build-$number/$artifact" || true
  done
  echo "Jenkins build $number: $result"
  [[ "$result" == SUCCESS ]]
}
failed=0
wait_build 1 || failed=1
curl -fsS -X POST "$url/buildWithParameters?SERVICE=dispatch&MODE=build&PUBLISH_IMAGE=false&PUBLISH_GITOPS_BRANCH=false" >/dev/null
wait_build 2 || failed=1
curl -fsS -X POST "$url/buildWithParameters?SERVICE=shipping&MODE=build&PUBLISH_IMAGE=false&PUBLISH_GITOPS_BRANCH=false" >/dev/null
wait_build 3 || failed=1
exit "$failed"
