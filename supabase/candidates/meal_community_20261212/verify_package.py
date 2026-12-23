"""Verify exact deployment source bytes; no network or mutation."""
import hashlib
import json
from pathlib import Path

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
def verify():
    manifest=json.loads((HERE/'package-manifest.json').read_text())
    for name,item in manifest['files'].items():
        path=ROOT/name
        data=path.read_bytes()
        if hashlib.sha256(data).hexdigest()!=item['sha256'] or len(data)!=item['bytes']:
            raise SystemExit('STOP: package drift: '+name)
    print(f"PACKAGE PASS: {len(manifest['files'])} files")
if __name__=='__main__': verify()
