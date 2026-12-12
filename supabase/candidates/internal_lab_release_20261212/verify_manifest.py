"""Check reviewed package bytes, without rebuilding or connecting to anything."""
import hashlib
import json
from build_release import HERE, ROOT
m=json.loads((HERE/'manifest.json').read_text())
for name,digest in m['sources'].items():
    assert hashlib.sha256((ROOT/name).read_bytes()).hexdigest()==digest, name+' changed; rebuild + re-test required'
for name,digest in m['package_inputs'].items():
    assert hashlib.sha256((HERE/name).read_bytes()).hexdigest()==digest, name+' changed; rebuild + re-test required'
for name in ('install','preflight'):
    assert hashlib.sha256((HERE/(name+'.sql')).read_bytes()).hexdigest()==m[name+'_sha256'],name+' differs from manifest'
r=json.loads((HERE/'test-result.json').read_text())
assert r['status']=='PASS' and r['install_sha256']==m['install_sha256'],'isolated results do not cover this package'
print('PASS: candidate source, operational input, preflight, install and isolated result hashes agree')
