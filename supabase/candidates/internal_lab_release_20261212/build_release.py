"""Build files only; no network or database execution. Existing source candidates stay intact."""
import hashlib
import json
import pathlib
import re

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
INPUTS = [
 'supabase/candidates/internal_grades_phase1/candidate.sql',
 'supabase/candidates/internal_admissions_phase1/candidate.sql',
 'supabase/candidates/internal_admissions_phase1/catalog_seed.sql',
 'supabase/candidates/internal_admissions_phase1/scenario.sql',
 'supabase/candidates/school_exams_phase1/candidate.sql',
 'supabase/candidates/internal_lab_release_20261212/runtime_controls.sql',
]
SCHOOL_GUARD = "do $$ begin if current_setting('legendstudy.isolated',true) is distinct from 'yes' then raise exception 'ISOLATED_ONLY'; end if; end $$;"
def build():
    manifest = {'revision': '20261212.1', 'status': 'CANDIDATE_OFF_NOT_DEPLOYED', 'sources': {}}
    parts = ['-- GENERATED CANDIDATE: Owner execution only after separate approval.\n-- No fixtures. Atomic installation; all feature access remains OFF.\nbegin;', (HERE/'00-preflight.sql').read_text()]
    metadata=json.loads((HERE/'metadata-observation.json').read_text())
    for f in metadata['lifecycle']:
        name=f['name']+'('+('uuid' if f['signature'] else '')+')'
        parts.append("do $$begin if md5(pg_get_functiondef('"+name+"'::regprocedure))<>'"+f['md5']+"' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: "+name+"';end if;end $$;")
    seed=(ROOT/INPUTS[2]).read_text()
    university_ids=sorted(set(re.findall(r'"university_id": "([0-9a-f-]{36})"',seed)))
    assert university_ids, 'catalog university dependencies missing'
    expected=','.join("'"+u+"'::uuid" for u in university_ids)
    parts.append("do $$begin if exists(select 1 from unnest(array["+expected+"])u where not exists(select 1 from public.universities v where v.id=u)) then raise exception 'UNIVERSITY_CATALOG_DEPENDENCY_MISSING';end if;end $$;")
    (HERE/'preflight.sql').write_text('-- Read-only metadata and public university IDs only.\n'+ '\n\n'.join(parts[1:])+'\n')
    manifest['preflight_sha256']=hashlib.sha256((HERE/'preflight.sql').read_bytes()).hexdigest()
    manifest['package_inputs']={name:hashlib.sha256((HERE/name).read_bytes()).hexdigest() for name in ['00-preflight.sql','20-postflight.sql','30-off.sql','40-guarded-enable.sql','50-recovery.sql','metadata-observation.json','build_release.py']}
    for path in INPUTS:
        content=(ROOT/path).read_text()
        manifest['sources'][path]=hashlib.sha256(content.encode()).hexdigest()
        # Existing files own top-level BEGIN/COMMIT only; function bodies use BEGIN
        # without a semicolon on its own line. Fail if that convention changes.
        content=re.sub(r'^\s*(?:begin|commit);\s*$', '',content,flags=re.M|re.I)
        if path.endswith('school_exams_phase1/candidate.sql'):
            assert content.count(SCHOOL_GUARD)==1, 'school guard changed; manual review required'
            content=content.replace(SCHOOL_GUARD,'-- Isolated-only guard replaced by explicit atomic release/OFF contract.')
        parts.append('-- SOURCE: '+path+'\n'+content)
    parts += [(HERE/'20-postflight.sql').read_text(), 'commit;\n']
    output='\n\n'.join(parts)
    (HERE/'install.sql').write_text(output)
    manifest['install_sha256']=hashlib.sha256(output.encode()).hexdigest()
    (HERE/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    return manifest
if __name__=='__main__':
    m=build(); print(json.dumps({'source_count':len(m['sources']),'install_sha256':m['install_sha256']}))
