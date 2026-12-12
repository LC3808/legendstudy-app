"""Generate a separate default-OFF calendar follow-up from pinned deployed code."""
import hashlib,json,re,subprocess
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'supabase/candidates/internal_admissions_calendar_20261212'
SOURCE='64460758af9a70be5c84e93006113aef6ea29345'
original=subprocess.run(['git','show',SOURCE+':supabase/candidates/admissions_dday_20261120/install.sql'],cwd=ROOT,check=True,capture_output=True,text=True).stdout

def function(name):
    match=re.search(r'create function '+re.escape(name)+r'\(.*?\$\$;',original,re.S)
    if not match:raise RuntimeError(name)
    return match.group().replace('create function ','create or replace function ',1)
def replace(text,old,new):
    assert text.count(old)==1,(old,text.count(old))
    return text.replace(old,new)

sync=function('admissions_private.sync_owner')
sync=replace(sync,"  or exists(select 1 from public.student_schedule_preferences", "  or admissions_private.interest_match(p_owner,s.id)\n  or exists(select 1 from public.student_schedule_preferences")
sync=replace(sync,"and l.sync_status='MATCHED') into has_match;","and l.sync_status='MATCHED') or admissions_private.interest_match(p_owner,e.id) into has_match;")
meta=function('admissions_private.event_metadata')
meta=replace(meta," 'can_restore',p.status='DISMISSED' and e.verification_status='VERIFIED' and e.is_published and exists("," 'association_kind',case when admissions_private.interest_match(p_owner,e.id) then case when exists(select 1 from public.application_schedule_links l where l.owner_id=p_owner and l.official_event_id=e.id) then 'both' else 'interest' end else case when exists(select 1 from public.application_schedule_links l where l.owner_id=p_owner and l.official_event_id=e.id) then 'application' else 'unlinked' end end,\n 'admission_names',e.admission_names,'division_names',e.division_names,\n 'can_restore',p.status='DISMISSED' and e.verification_status='VERIFIED' and e.is_published and (admissions_private.interest_match(p_owner,e.id) or exists(")
meta=replace(meta,"and l.sync_status='MATCHED'),","and l.sync_status='MATCHED')),")
meta=replace(meta,"when not exists(select 1 from public.application_schedule_links l where l.owner_id=p.owner_id and l.official_event_id=e.id) then 'APPLICATION_NOT_MATCHED'", "when not (admissions_private.interest_match(p_owner,e.id) or exists(select 1 from public.application_schedule_links l where l.owner_id=p.owner_id and l.official_event_id=e.id)) then 'ASSOCIATION_NOT_MATCHED'")
meta=replace(meta,"'source_note',e.source_note,","'source_note',regexp_replace(e.source_note,'^\\[import_key=[^]]+\\] ',''),")
publish=function('public.admin_admission_schedule_save')
publish=replace(publish,"  union select owner_id from public.student_schedule_preferences where official_event_id=e.id order by 1 loop", "  union select owner_id from public.student_schedule_preferences where official_event_id=e.id\n  union select user_id from public.student_target_universities where admissions_private.interest_calendar_enabled() and university_id=e.university_id order by 1 loop")
preflight='''-- Metadata only. Separate candidate; do not append to the LAB release bundle.
do $$begin
 if to_regprocedure('admissions_private.interest_calendar_enabled()') is not null then raise exception 'INTEREST_CALENDAR_ALREADY_INSTALLED';end if;
 if to_regclass('public.student_target_universities') is null then raise exception 'TARGET_DEPENDENCY_MISSING';end if;
 if not(select relrowsecurity from pg_class where oid='public.student_target_universities'::regclass) then raise exception 'TARGET_RLS_REQUIRED';end if;
'''
for signature,md5 in [('admissions_private.sync_owner(uuid)','4180f4e50cacf179e36466b08ddfa481'),('admissions_private.event_metadata(uuid,uuid)','10584e9eb972fac26aa3cf6c1e7e342a'),('public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)','140c93a464e4f50b059e6d15589aa981')]:
    preflight+=f" if md5(pg_get_functiondef('{signature}'::regprocedure))<>'{md5}' then raise exception 'CALENDAR_PREIMAGE_CHANGED: {signature}';end if;\n"
preflight+='end $$;\n'
OUT.joinpath('interest-preflight.sql').write_text(preflight)
helpers='''
-- A private constant gate: only the database owner may replace its definition.
create function admissions_private.interest_calendar_enabled()returns boolean language sql stable security definer set search_path='' as $$select false$$;
create function admissions_private.interest_match(p_owner uuid,p_event uuid)returns boolean language plpgsql stable security definer set search_path='' as $$
declare found_match boolean;
begin
 if not admissions_private.interest_calendar_enabled() then return false;end if;
 -- Interest is not an application. An explicit year is mandatory. If the user
 -- specified a division, do not broaden it; unknown campus/track are shown as
 -- source scope, never asserted as the student's actual application context.
 select exists(select 1 from public.student_target_universities t join public.admission_schedule_events s on s.university_id=t.university_id and s.academic_year=t.admission_year
 where t.user_id=p_owner and s.id=p_event and t.status in ('interested','considering','planned')
 and (t.admission_type is null or t.admission_type='수시')
 and (nullif(btrim(t.intended_division),'') is null or exists(select 1 from unnest(s.division_names)d where admissions_private.normalized(d)=admissions_private.normalized(t.intended_division)))) into found_match;
 if found_match then return true;end if;
 -- Optional LAB goals supply an EXPLICIT catalog context even when the older
 -- target header has no year. No birth/grade/current-year inference is permitted.
 if to_regclass('public.internal_admissions_goals') is not null and to_regclass('public.internal_admissions_rule_catalog') is not null then
  execute $query$select exists(select 1 from public.internal_admissions_goals g join public.internal_admissions_rule_catalog c on c.id=g.catalog_id join public.student_target_universities t on t.id=g.target_university_id and t.user_id=g.user_id join public.admission_schedule_events s on s.university_id=c.university_id
   where g.user_id=$1 and not g.deleted and c.active and s.id=$2
   and c.metadata->>'admission_year'=s.academic_year::text
   and nullif(btrim(c.metadata->>'campus'),'') is not null
   and admissions_private.normalized(c.metadata->>'campus')=admissions_private.normalized(s.campus)
   and exists(select 1 from unnest(s.admission_names)n where admissions_private.normalized(n)=admissions_private.normalized(c.metadata->>'track'))
   and exists(select 1 from unnest(s.division_names)n where admissions_private.normalized(n)=admissions_private.normalized(c.metadata->>'unit')))$query$ into found_match using p_owner,p_event;
  return coalesce(found_match,false);
 end if;
 return false;
end $$;
'''
triggers='''
create function admissions_private.interest_changed()returns trigger language plpgsql security definer set search_path='' as $$
declare u uuid;
begin
 if admissions_private.interest_calendar_enabled() then
  -- No late catalog lock after existing owner locks: avoids reversal with account
  -- erasure/goal transactions. Screen-entry sync repairs concurrent uncommitted
  -- publication; unlike existing application publication this path is eventual.
  for u in select distinct v from unnest(array[case when tg_op<>'INSERT' then old.user_id end,case when tg_op<>'DELETE' then new.user_id end])v where v is not null order by v loop
   perform admissions_private.sync_owner(u);
  end loop;
 end if;
 return null;
end $$;
create trigger admission_interest_calendar_sync after insert or update or delete on public.student_target_universities for each row execute function admissions_private.interest_changed();
-- Run the optional connector again AFTER a separately approved LAB installation.
do $$begin
 if to_regclass('public.internal_admissions_goals') is not null then
  execute 'create trigger admission_goal_calendar_sync after insert or update or delete on public.internal_admissions_goals for each row execute function admissions_private.interest_changed()';
 end if;
end $$;
revoke all on function admissions_private.interest_calendar_enabled(),admissions_private.interest_match(uuid,uuid),admissions_private.interest_changed() from public,anon,authenticated,service_role;
'''
install='-- GENERATED; CANDIDATE ONLY. No seed/backfill; interest gate defaults OFF.\nbegin;\n'+preflight+helpers+sync+'\n'+meta+'\n'+publish+'\n'+triggers+'\ncommit;\n'
OUT.joinpath('interest-install.sql').write_text(install)
for enabled,name in [(False,'interest-off.sql'),(True,'interest-enable.sql')]:
    content='begin;\n'
    if enabled:content+="do $$begin if current_setting('legendstudy.calendar_interest_verified',true) is distinct from 'yes' then raise exception 'REAL_APPWEB_AUTH_ERASURE_VERIFICATION_REQUIRED';end if;end $$;\n"
    content+=f"create or replace function admissions_private.interest_calendar_enabled()returns boolean language sql stable security definer set search_path='' as $$select {str(enabled).lower()}$$;\n"
    content+="do $$declare u uuid;begin\n for u in select user_id from public.student_target_universities union select owner_id from public.student_schedule_preferences order by 1 loop\n perform admissions_private.sync_owner(u);end loop;end $$;\ncommit;\n"
    OUT.joinpath(name).write_text(content)
OUT.joinpath('interest-connect-lab.sql').write_text("-- Optional, only after LAB domain installation. No new tables or data mutation.\nbegin;\ndo $$begin\n if to_regprocedure('admissions_private.interest_changed()') is null or to_regclass('public.internal_admissions_goals') is null then raise exception 'LAB_CALENDAR_DEPENDENCY_MISSING';end if;\n if not exists(select 1 from pg_trigger where tgname='admission_goal_calendar_sync' and tgrelid='public.internal_admissions_goals'::regclass) then\n create trigger admission_goal_calendar_sync after insert or update or delete on public.internal_admissions_goals for each row execute function admissions_private.interest_changed();end if;\nend $$;\ncommit;\n")
manifest=dict(status='CANDIDATE_OFF_NOT_DEPLOYED',source_commit=SOURCE,existing_calendar_source_sha256=hashlib.sha256(original.encode()).hexdigest(),files={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in OUT.glob('interest-*.sql')})
manifest['adapter_sha256']=hashlib.sha256(Path(__file__).with_name('calendar_import.py').read_bytes()).hexdigest()
manifest['generator_sha256']=hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
manifest['official_records_sha256']=hashlib.sha256((OUT/'reviewed-events.json').read_bytes()).hexdigest()
OUT.joinpath('interest-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print(json.dumps({'interest_install_sha256':manifest['files']['interest-install.sql'],'new_tables':0,'new_public_rpc':0,'default_enabled':False}))
