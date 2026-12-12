"""Offline packaging only; never downloads or deploys. Preserve the verified v39 worker."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
MANIFEST = json.loads((HERE / 'worker-manifest.json').read_text())

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def verify(directory, phase):
    expected = MANIFEST['files']
    actual = {p.name for p in directory.glob('*.ts') if not p.name.endswith('_test.ts')}
    if actual != set(expected):
        raise SystemExit('STOP: worker file inventory differs')
    for name, hashes in expected.items():
        if digest(directory / name) != hashes[phase]:
            raise SystemExit('STOP: worker source drift: ' + name)
    print(phase.upper() + ' MATCH: 11 runtime files')

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('mode', choices=['before', 'after', 'prepare'])
parser.add_argument('directory', type=Path, help='downloaded worker source directory')
parser.add_argument('--output', type=Path, help='new isolated Supabase project directory')
args = parser.parse_args()
if args.mode != 'prepare':
    verify(args.directory, args.mode)
else:
    verify(args.directory, 'before')
    if args.output is None or args.output.exists():
        raise SystemExit('STOP: --output must be a new directory')
    replacement = ROOT / 'supabase/functions/account-deletion-worker/storage.ts'
    if digest(replacement) != MANIFEST['files']['storage.ts']['after']:
        raise SystemExit('STOP: reviewed storage replacement differs')
    destination = args.output / 'supabase/functions/account-deletion-worker'
    destination.mkdir(parents=True)
    for name in MANIFEST['files']:
        shutil.copyfile(replacement if name == 'storage.ts' else args.directory / name,
                        destination / name)
    (args.output / 'supabase/config.toml').write_text(
        '[functions.account-deletion-worker]\nverify_jwt = false\n')
    verify(destination, 'after')
    print('Prepared only storage.ts change; no deployment performed')
