"""Local QA only. Restore actual Track C catalog function bodies on the minimal D4 fixture."""
from pathlib import Path
import json
import d5_fixture  # prints the local-only guard and Track C seed
import d5

sql=(Path('supabase/candidates/track_c/catalog.sql')).read_text()
print("""
alter table public.admission_campuses add column region text;
alter table public.admission_units add column region text,add column field text,add column scope_label text;
alter table public.admission_tracks add column verification_status text,add column kind text,add column url text;
""")
print(sql[sql.index('create table public.admission_university_info'):sql.index('create table public.admission_campuses')])
print(sql[sql.index('create function public.admissions_catalog_rows'):sql.index('create function public.admissions_unit_detail')])
targets=json.loads((d5.DATA/'required.json').read_text())
for t in targets:
    for c in t.get('known_campuses',[]):
        print("insert into public.admission_campuses(university_id,id,name) values('%s','%s','%s') on conflict do nothing;"%
              (t['id'],c['id'],c['name']))
print("revoke all on public.admission_university_info from public,anon,authenticated;")
print("update public.universities set name='강원대학교' where id='d3375d8b-2ce3-4ff8-a95c-6d8127b149a7';")
