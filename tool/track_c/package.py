"""Build four standalone SQL files outside Git from an extracted C0 tree."""
import argparse
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
sql = root / 'supabase/candidates/track_c'


def expand(name, seed):
    for line in (sql / name).read_text(encoding='utf-8').splitlines():
        if line == r'\set ON_ERROR_STOP on':
            continue
        if line.startswith('\\ir '):
            yield from expand(line[4:], seed)
        elif line == r'\i :seed':
            yield seed
        elif line.startswith('\\'):
            raise ValueError(line)
        else:
            yield line


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', required=True, type=Path)
    parser.add_argument('--out', required=True, type=Path)
    args = parser.parse_args()
    if root in args.out.resolve().parents:
        parser.error('Choose a new directory outside the repository')
    seed = subprocess.check_output(
        [sys.executable, '-B', str(Path(__file__).with_name('catalog_seed.py')),
         '--source', str(args.source.resolve())], encoding='utf-8')
    args.out.mkdir(mode=0o700)
    for i, step in enumerate(('preflight', 'install', 'postflight', 'rollback'), 1):
        content = '\n'.join(expand(step + '.sql', seed))
        (args.out / f'{i:02}_{step}.sql').write_text(content + '\n', encoding='utf-8')
