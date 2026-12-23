"""Build a private psql review package. Does not connect to any database.

Usage: python3 -B bundle.py PRIVATE/import96_long NEW_OUTSIDE_GIT
Each numbered script runs in a new psql -X session after separate approval.
No QA accounts are granted access by this package.
"""
from pathlib import Path
from hashlib import sha256
import os
import sys

HERE = Path(__file__).resolve().parent
PIN = '60e684e5b2548fdf34d12743177e295fa938c6f516116e1d3c07be37ff7b245b'
GOALS = {
    'goals.sql': '63d93171ce67e8d530e2a68356c3d7538241c3e653f978d4a42819c3552908bb',
    'grade_goals.sql': '5535d16351f63803b398af77e90b6a8d4d680794e7707071ae97da00b9a11e9c',
}


def checked(path, pin):
    data = path.read_bytes()
    if sha256(data).hexdigest() != pin:
        raise ValueError(f'Unexpected input revision {path.name}')
    return data


def build(track, out):
    if any((d / '.git').exists() for d in out.parents):
        raise ValueError('Never write private payloads into Git')
    os.umask(0o077)
    manifest = checked(track / 'SHA256SUMS', PIN).decode().splitlines()
    inputs = {}
    for line in manifest:
        checksum, name = line.split()
        inputs[name] = checked(track / name, checksum)
    # Preserve review literals byte for byte. Reuse the same transaction for
    # Track C and both goals so no half-installed state can become visible.
    out.mkdir(mode=0o700)
    for name in ['start.sql', 'check.sql', 'verify.sql', 'qa.sql', 'projection.sql', 'data.sql']:
        (out / name).write_bytes(inputs[name])
    for name, pin in GOALS.items():
        sql = checked(HERE / name, pin).decode()
        if sql.count('\nbegin;') != 1 or not sql.endswith('commit;\n'):
            raise ValueError('Goal transaction boundaries changed')
        (out / name).write_text(sql.split('\nbegin;\n', 1)[1].removesuffix('commit;\n'))
    for name in ['bundle_pre.sql', 'bundle_post.sql', 'bundle_revoke.sql']:
        (out / name).write_bytes((HERE / name).read_bytes())
    for name, body in inputs.items():
        if not name[0].isdigit():
            continue
        text = body.decode()
        if name.startswith(('01_', '02_')):
            text = text.replace(r'\ir check.sql', '\\ir bundle_pre.sql\n\\ir check.sql')
        if name.startswith('02_'):
            text = text.replace(r'\ir verify.sql', '\\ir goals.sql\n\\ir grade_goals.sql\n\\ir verify.sql')
        if name.startswith(('02_', '03_')):
            text = text.replace(r'\ir verify.sql', '\\ir verify.sql\n\\ir bundle_post.sql')
        if name.startswith('04_'):
            text = text.replace('commit;', '\\ir bundle_revoke.sql\ncommit;')
        (out / name).write_text(text)
    hashes = ''.join(f'{sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in sorted(out.glob('*.sql')))
    (out / 'SHA256SUMS').write_text(hashes)
    print(sha256(hashes.encode()).hexdigest(), ' SHA256SUMS')


if __name__ == '__main__':
    build(Path(sys.argv[1]).resolve(strict=True), Path(sys.argv[2]).resolve())
