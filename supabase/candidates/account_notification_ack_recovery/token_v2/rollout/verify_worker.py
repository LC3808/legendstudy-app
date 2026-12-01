"""Read-only: compare downloaded function sources with reviewed manifests."""
import argparse,hashlib,json
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('mode',choices=['before','after']);p.add_argument('directory',type=Path);a=p.parse_args()
m=json.loads(Path(__file__).with_name('worker-manifest.json').read_text())
failed=[]
for name,hashes in m['files'].items():
 f=a.directory/name
 if not f.is_file() or hashlib.sha256(f.read_bytes()).hexdigest()!=hashes[a.mode]:failed.append(name)
extra=[]
for f in a.directory.glob('*.ts'):
 if f.name in m['files'] or f.name.endswith('_test.ts'):continue
 if hashlib.sha256(f.read_bytes()).hexdigest()!=m.get('non_runtime_source_files',{}).get(f.name):extra.append(f.name)
if failed or extra:raise SystemExit('STOP source drift: '+','.join(failed+extra))
print(a.mode.upper()+' SOURCE MATCH: '+str(len(m['files']))+' files; no deployment performed')
