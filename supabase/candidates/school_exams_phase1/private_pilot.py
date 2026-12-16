"""Generate, never execute, private two-account SQL. Keep rendered SQL out of Git."""
from pathlib import Path
from uuid import UUID
import os


def build(first, second):
    a,b=UUID(first),UUID(second)
    if a==b or not a.int or not b.int:
        raise ValueError("Two distinct test accounts required")
    raw=Path(__file__).with_name('candidate.sql').read_text()
    header,body=raw.split('create table public.school_exam_uploads (',1)
    if 'ISOLATED_ONLY' not in header or not body.rstrip().endswith('commit;'):
        raise ValueError("Review candidate before packaging")
    body='create table public.school_exam_uploads ('+body.rstrip()[:-7]
    body=body.replace('public.account_service_allowed()', 'public.school_exam_pilot()')
    for marker in (' if p_filters is null',' select * into u from public.school_exam_uploads where id=p_id;'):
        if body.count(marker)!=1: raise ValueError(marker)
        body=body.replace(marker," if not public.school_exam_pilot() then raise exception 'AUTH_REQUIRED';end if;\n"+marker)
    marker=' select exists(select 1 from public.school_exam_assets a join'
    if body.count(marker)!=1: raise ValueError(marker)
    body=body.replace(marker,' select public.school_exam_pilot() and exists(select 1 from public.school_exam_assets a join')
    return f"""begin;
do $$ begin
 if (select count(*) from auth.users where id in ('{a}','{b}'))<>2
 or exists(select 1 from storage.buckets where id like 'school-exam-%')
 or not (select relrowsecurity from pg_class where oid='storage.objects'::regclass)
 then raise exception 'PILOT_PREFLIGHT_FAILED';end if;
end $$;
create function public.school_exam_pilot() returns boolean language sql stable security definer set search_path='' as $$
 select coalesce(auth.uid() in ('{a}','{b}') and public.account_service_allowed(),false)
$$;
revoke all on function public.school_exam_pilot() from public,anon;
grant execute on function public.school_exam_pilot() to authenticated,anon;
""" + body + """
alter table public.school_exam_uploads alter column synthetic set default true;
alter table public.school_exam_uploads add constraint pilot_only check (synthetic);
alter table public.school_exam_versions add constraint no_paid_rewards check (reward in ('test','void','pending'));
alter table public.school_exam_jobs add constraint no_live_jobs check (entitlement is null or entitlement='fixture');
revoke execute on function public.school_exam_queue_erasure(),public.school_exam_index(),public.school_exam_check_publication(),public.school_result_cleanup() from public,anon,authenticated;
revoke execute on function public.school_exam_search(jsonb,boolean),public.school_exam_files(uuid),public.school_exam_begin_upload(uuid,jsonb,text,jsonb),public.school_exam_finish_upload(uuid),public.school_exam_withdraw(uuid,int),public.school_exam_request(uuid,int,text,text,uuid),public.school_exam_library() from public,anon;
notify pgrst,'reload schema';
commit;
"""


if __name__=='__main__':
    print(build(os.environ['PILOT_A'],os.environ['PILOT_B']))
