"""Prepare a disposable PG17 fixture with pinned M9.4 and D1, no prior installers."""
from pathlib import Path
import sys
import json
from uuid import UUID
from build import ROOT, digest

sys.path.insert(0,str(Path('supabase/candidates/app96_m9').resolve()))
from integration_v3 import setup

m9 = ROOT/'M9_20261223/m9-20261223.4/02_install.sql'
assert digest(m9)=='2e5f0fab4d3c1ed145af03bfb824824b3326d1f6aef4ff07e7e65cd080b751dd'
package = m9.read_text()
def items():
    return [q for line in package.splitlines()
            if line.startswith("select 'm9-20261223.4',(q->>'question_id')")
            for q in json.loads(line.split("jsonb_array_elements('",1)[1].rsplit("'::jsonb)",1)[0].replace("''","'"))]

if __name__ == '__main__':
    print(r"\set ON_ERROR_STOP on")
    for step in setup(items,lambda:[package]):
        print(step.replace('create role authenticated;','').replace('create role anon;',''))
    print("alter table auth.users add column deleted_at timestamptz;")
    print((ROOT/'TrackD_20261224/app96_d/02_install.sql').read_text())
