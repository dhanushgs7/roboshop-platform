"""Offline repository contract checks (not a substitute for Terraform/Kubernetes schema validation)."""
import argparse
import re
import sys
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "k8s/k8-roboshop"
OVERLAYS = ROOT / "k8s/argocd-manifests"
SERVICES = {"mongodb", "mysql", "redis", "rabbitmq", "catalogue", "user", "cart", "shipping", "payment", "frontend", "dispatch"}
DATABASES = {"mongodb", "mysql", "redis", "rabbitmq"}
PORTS = {"mongodb": 27017, "mysql": 3306, "redis": 6379, "rabbitmq": 5672, "frontend": 80}
ENVS = ("dev", "sit", "uat", "prod")


def docs(file):
    return [doc for doc in yaml.safe_load_all(file.read_text()) if doc]


def validate_workloads(resources, environment=None):
    by_kind = lambda kind: [obj for obj in resources if obj["kind"] == kind]
    deployments = {obj["metadata"]["name"]: obj for obj in by_kind("Deployment")}
    services = {obj["metadata"]["name"]: obj for obj in by_kind("Service")}
    claims = {obj["metadata"]["name"]: obj for obj in by_kind("PersistentVolumeClaim")}
    assert set(deployments) == SERVICES, f"Workload inventory: {set(deployments) ^ SERVICES}"
    assert set(services) == SERVICES - {"dispatch"}, "Service inventory differs"
    assert set(claims) == {name + "-data" for name in DATABASES}, "PVC inventory differs"
    assert not by_kind("Secret"), "Do not commit credential Secret objects"
    assert any(p["metadata"]["name"] == "default-deny-ingress" for p in by_kind("NetworkPolicy"))
    assert services["frontend"]["spec"].get("type", "ClusterIP") == "ClusterIP"
    frontend = deployments["frontend"]["spec"]["template"]["spec"]["containers"][0]
    assert services["frontend"]["spec"]["ports"][0]["port"] == 80
    assert services["frontend"]["spec"]["ports"][0]["targetPort"] == 8080
    assert frontend["ports"][0]["containerPort"] == 8080
    assert frontend["startupProbe"]["tcpSocket"]["port"] == 8080
    assert all(frontend[name]["httpGet"]["port"] == 8080 for name in ("readinessProbe","livenessProbe"))
    policy=next(p for p in by_kind("NetworkPolicy") if p["metadata"]["name"]=="allow-frontend")
    assert policy["spec"]["ingress"][0]["ports"][0]["port"] == 8080
    for name, deployment in deployments.items():
        spec = deployment["spec"]
        pod = spec["template"]["spec"]
        labels = spec["template"]["metadata"]["labels"]
        container = pod["containers"][0]
        assert labels["component"] == name
        assert all(labels[k] == v for k, v in spec["selector"]["matchLabels"].items())
        assert pod["automountServiceAccountToken"] is False
        assert container["resources"]["requests"] and container["resources"]["limits"]
        assert container["securityContext"]["allowPrivilegeEscalation"] is False
        if name != "dispatch":
            assert all(x in container for x in ("startupProbe", "readinessProbe", "livenessProbe")), name
            assert services[name]["spec"]["ports"][0]["port"] == PORTS.get(name, 8080)
            assert all(labels[k] == v for k, v in services[name]["spec"]["selector"].items())
        if name in DATABASES:
            assert spec["replicas"] == 1 and spec["strategy"]["type"] == "Recreate"
            assert pod["volumes"][0]["persistentVolumeClaim"]["claimName"] == name + "-data"
        elif environment == "prod":
            assert spec["replicas"] == 2
        for item in container.get("env", []):
            # Passwords must be secret references rather than literal env values.
            if "PASS" in item["name"]:
                assert "secretKeyRef" in item.get("valueFrom", {}), item["name"]
    if environment:
        ns = "roboshop-" + environment
        assert [o["metadata"]["name"] for o in by_kind("Namespace")] == [ns]
        for obj in resources:
            if obj["kind"] != "Namespace":
                assert obj["metadata"]["namespace"] == ns, (obj["kind"], obj["metadata"]["name"])
    return len(deployments)


def validate_repository():
    base_cfg = docs(BASE / "kustomization.yaml")[0]
    resources = [obj for item in base_cfg["resources"] for obj in docs(BASE / item)]
    assert validate_workloads(resources) == 11
    for env in ENVS:
        overlay = OVERLAYS / f"roboshop-{env}"
        cfg = docs(overlay / "kustomization.yaml")[0]
        assert cfg["namespace"] == "roboshop-" + env
        assert (overlay / "../../k8-roboshop").resolve() == BASE
        assert set(cfg["resources"]) == {"01-namespace.yaml", "../../k8-roboshop"}
        assert docs(overlay / "01-namespace.yaml")[0]["metadata"]["name"] == cfg["namespace"]
        assert set(p.name for p in overlay.glob("*.yaml")) == {"01-namespace.yaml", "kustomization.yaml"}
        for img in cfg.get("images", []):
            assert re.fullmatch(r"sha256:[0-9a-f]{64}", img["digest"])
        argo = docs(ROOT / "k8s/argocd" / f"roboshop-{env}.yaml")[0]
        assert argo["kind"] == "Application"
        assert argo["spec"]["source"]["path"] == f"k8s/argocd-manifests/roboshop-{env}"
        assert argo["spec"]["destination"]["namespace"] == cfg["namespace"]
        assert ("automated" in argo["spec"]["syncPolicy"]) == (env == "dev")
    stacks = list((ROOT / "terraform/roboshop-infra-eks-dev").glob("*/"))
    assert len(stacks) == 10
    for stack in stacks:
        code = "\n".join(p.read_text() for p in stack.glob("*.tf"))
        variables = re.findall(r'^variable\s+"([^"]+)"', code, re.M)
        assert len(variables) == len(set(variables)), f"Duplicate variables: {stack.name}"
        for var in re.findall(r'\bvar\.(\w+)', code):
            assert var in variables, f"Undeclared variable {var} in {stack.name}"
        local_refs = set(re.findall(r'\blocal\.(\w+)', code))
        assignments = set(re.findall(r'^\s*(\w+)\s*=', code, re.M))
        assert local_refs <= assignments, f"Missing local values in {stack.name}: {local_refs - assignments}"
        provider = (stack / "provider.tf").read_text()
        assert '\nprovider "aws" {' in provider and 'use_lockfile = true' in provider
        assert not re.search(r'\bbucket\s*=\s*"', provider), f"Hardcoded bucket: {stack.name}"
        assert '?ref=main' not in code
    for p in (ROOT / "k8s").rglob("*.yaml"):
        docs(p)
    print("PASS: 11 base workloads, four overlays, Argo CD mappings, PVC/probe/resource/credential contracts, ten Terraform stack reference checks.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rendered", type=Path)
    parser.add_argument("--environment", choices=ENVS)
    args = parser.parse_args()
    if args.rendered:
        assert args.environment, "--environment required with --rendered"
        count = validate_workloads(docs(args.rendered), args.environment)
        print(f"PASS: {count} rendered workloads in {args.environment}")
    else:
        validate_repository()


if __name__ == "__main__":
    try:
        main()
    except (AssertionError, KeyError, ValueError) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        sys.exit(1)
