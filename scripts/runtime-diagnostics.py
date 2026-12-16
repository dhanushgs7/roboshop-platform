"""Report only redacted error lines from the ephemeral kind cluster."""
import base64
import json
import re
import subprocess

def kubectl(*args):
    return subprocess.run(["kubectl",*args],capture_output=True,text=True,timeout=20,check=False).stdout

def main():
    if kubectl("config","current-context").strip()!="kind-roboshop-ci":
        raise SystemExit("Diagnostics only on CI's disposable cluster")
    ns="roboshop-dev"
    values=[]
    for name in ("mysql-credentials","rabbitmq-credentials"):
        raw=kubectl("-n",ns,"get","secret",name,"-o","json")
        if not raw:
            continue
        for value in json.loads(raw).get("data",{}).values():
            decoded=base64.b64decode(value).decode(errors="replace")
            if len(decoded)>3:
                values.extend([value,decoded])
    patt=re.compile(r"error|exception|failed|denied|fatal|nginx:|caused by|refused|unable",re.IGNORECASE)
    for deployment in ("frontend","shipping","payment","dispatch","mysql"):
        print("==",deployment,"==")
        for previous in (False,True):
            lines=kubectl("-n",ns,"logs",f"deployment/{deployment}","--tail=120",*(["--previous"] if previous else [])).splitlines()
            for line in [line for line in lines if patt.search(line)][-12:]:
                for value in sorted(values,key=len,reverse=True):
                    line=line.replace(value,"[REDACTED]")
                # Extra conservative redaction of common credential key/value pairs.
                line=re.sub(r"(?i)(password|passwd|token|secret)(\\s*[=:]\\s*)[^\\s,;]+",r"\\1\\2[REDACTED]",line)
                print(line[:500])
if __name__=="__main__":
    main()
