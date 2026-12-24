"""Complete the disposable D4 fixture with pinned C0 metadata. No account exports."""
import json
import subprocess
from d5_scope import identity, clean
from d5 import DATA

print(r"""\set ON_ERROR_STOP on
do $$begin if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null then raise exception 'local only'; end if; end $$;
alter table public.admission_tracks add column source_sha256 text;
""")
targets=json.loads((DATA/'required.json').read_text())
units={}
tracks=[]
ids={t['id'] for t in targets}
for x in json.loads(subprocess.check_output(['git','show','eb62cf6c:data/internal_admissions/institutional_quotas_2028.json']))['records']:
    u=x['university_id']
    if u not in ids:
        continue
    key=identity(u,2028,None,' '.join(x['region_as_published'].split()),clean(x['campus_as_published']),x['unit'])
    units[key]=[key,u,x['unit']]
    tracks.append([x['id'],key,x['track'],x['phase'][:2],x['source_sha256']])
print("""insert into public.universities(id,name,is_active) select distinct (x->>'id')::uuid,x->>'name',(x->>'active')::boolean
from jsonb_array_elements($a$%s$a$) x on conflict(id) do nothing;
insert into public.admission_units(id,university_id,name,campus_state,year,is_active)
 select (x->>0)::uuid,(x->>1)::uuid,x->>2,'unknown',2028,true from jsonb_array_elements($a$%s$a$) x;
insert into public.admission_tracks(id,unit_id,name,phase,source_sha256,is_active)
 select (x->>0)::uuid,(x->>1)::uuid,x->>2,x->>3,x->>4,true from jsonb_array_elements($a$%s$a$) x;
""" % tuple(json.dumps(a,ensure_ascii=False) for a in (targets,list(units.values()),tracks)))
