"""Owner-run deployment wrapper: DB guard must succeed before either Edge deployment.
No credentials in arguments/files. Supabase CLI uses the existing authenticated profile.
"""
import argparse
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PROJECT = 'stlhijzpjfgwwdgunlsd'

def run(worker_project, execute=False):
    subprocess.run([sys.executable, str(HERE / 'verify_package.py')], check=True)
    source = worker_project / 'supabase/functions/account-deletion-worker'
    subprocess.run([sys.executable, str(HERE / 'prepare_worker.py'), 'after', str(source)], check=True)
    subprocess.run(['supabase', 'db', 'query', '--linked', '--project-ref', PROJECT,
                    '--file', str(HERE / 'deployment_guard.sql')], check=True)
    commands = [
        ['supabase', 'functions', 'deploy', 'meal-media', '--project-ref', PROJECT,
         '--workdir', str(ROOT), '--no-verify-jwt', '--use-api'],
        ['supabase', 'functions', 'deploy', 'account-deletion-worker', '--project-ref', PROJECT,
         '--workdir', str(worker_project), '--no-verify-jwt', '--use-api'],
    ]
    if not execute:
        print('GUARD PASS; deployment not requested')
        return
    for command in commands:
        subprocess.run(command, check=True)

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--worker-project', type=Path, required=True)
    parser.add_argument('--owner-approved-deploy', action='store_true',
                        help='Use only after Owner approves this exact package')
    args = parser.parse_args()
    run(args.worker_project.resolve(), args.owner_approved_deploy)
