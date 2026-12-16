"""Apply the reviewed dependency changes without depending on JSON whitespace."""
import json
import sys
from pathlib import Path

def harden(path):
    data=json.loads(path.read_text())
    dependencies=data["dependencies"]
    if dependencies.get("@instana/collector")!="^1.132.2" or dependencies.get("mongodb")!="^4.7.0":
        raise ValueError("Unexpected upstream dependency contract; review security patch")
    del dependencies["@instana/collector"]
    dependencies["mongodb"]="7.8.0"
    path.write_text(json.dumps(data,indent=2)+"\n")

if __name__=="__main__":
    harden(Path(sys.argv[1]))
