"""Resolve image imports by the selected service, never an arbitrary image name."""
import argparse,re
from pathlib import Path
import yaml
BASE=Path(__file__).resolve().parents[1]/"k8s/k8-roboshop"
SERVICES=("catalogue","user","cart","shipping","payment","frontend","dispatch")
def resolve(service,digest="",publish=False):
    if service not in SERVICES: raise ValueError("Unknown service")
    dep=next(x for x in yaml.safe_load_all((BASE/service/"deployment.yaml").read_text()) if x["kind"]=="Deployment")
    image=dep["spec"]["template"]["spec"]["containers"][0]["image"]
    if image.startswith("roboshop-local/"): raise ValueError("Local service: use build mode, not import")
    if digest and not re.fullmatch(r"sha256:[0-9a-f]{64}",digest): raise ValueError("Expected sha256 digest")
    if publish and not digest and "@" not in image: raise ValueError("Publishing an import requires a verified immutable digest")
    if digest:
        image=image.split("@")[0].rsplit(":",1)[0] if ":" in image.split("@")[0] else image.split("@")[0]
        return image+"@"+digest
    return image
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--service",choices=SERVICES,required=True)
    p.add_argument("--digest",default="")
    p.add_argument("--publish",choices=("true","false"),default="false")
    args=p.parse_args()
    try: print(resolve(args.service,args.digest,args.publish=="true"))
    except ValueError as e: p.error(str(e))
if __name__=="__main__":main()
