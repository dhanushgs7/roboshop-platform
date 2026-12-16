"""Update one Kustomize image override by immutable digest; never push or deploy."""
import argparse
import re
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
ENVS = ("dev", "sit", "uat", "prod")
SERVICES = ("catalogue", "user", "cart", "shipping", "payment", "frontend", "dispatch")


def path(environment):
    return ROOT / "k8s" / "argocd-manifests" / f"roboshop-{environment}" / "kustomization.yaml"


def original_image(service):
    docs = yaml.safe_load_all((ROOT / "k8s" / "k8-roboshop" / service / "deployment.yaml").read_text())
    deployment = next(d for d in docs if d and d["kind"] == "Deployment")
    return deployment["spec"]["template"]["spec"]["containers"][0]["image"].split(":")[0]


def promote(environment, service, image=None, digest=None, source=None):
    name = original_image(service)
    if source:
        if ENVS.index(environment) != ENVS.index(source) + 1:
            raise ValueError("Promote in sequence: dev -> sit -> uat -> prod")
        overrides = yaml.safe_load(path(source).read_text()).get("images", [])
        entry = next((x for x in overrides if x["name"] == name), None)
        if not entry or "digest" not in entry:
            raise ValueError(f"{service} has no released digest in {source}")
        image, digest = entry["newName"], entry["digest"]
    elif environment != "dev":
        raise ValueError("New image digests enter dev first; use --from for later environments")
    if not image or not re.fullmatch(r"[0-9]{12}\.dkr\.ecr\.[a-z0-9-]+\.amazonaws\.com/[a-z0-9][a-z0-9/_.-]*", image) or not image.endswith("/" + service):
        raise ValueError("Expected an ECR repository URL for the selected service (without tag)")
    if not digest or not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise ValueError("Expected an immutable sha256 digest")
    target = path(environment)
    data = yaml.safe_load(target.read_text())
    overrides = [x for x in data.get("images", []) if x["name"] != name]
    overrides.append({"name": name, "newName": image, "digest": digest})
    data["images"] = sorted(overrides, key=lambda x: x["name"])
    target.write_text(yaml.safe_dump(data, sort_keys=False))
    print(f"Updated {target.relative_to(ROOT)} for {service}; review/commit the manifest.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--environment", choices=ENVS, required=True)
    parser.add_argument("--service", choices=SERVICES, required=True)
    parser.add_argument("--image")
    parser.add_argument("--digest")
    parser.add_argument("--from", dest="source", choices=ENVS)
    args = parser.parse_args()
    if args.source and (args.image or args.digest):
        parser.error("Use --from OR --image/--digest, not both")
    try:
        promote(args.environment, args.service, args.image, args.digest, args.source)
    except ValueError as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
