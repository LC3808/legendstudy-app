"""Build member SQL from the guarded candidate. Does not connect or deploy."""
from pathlib import Path


def build():
    sql=Path(__file__).with_name('candidate.sql').read_text()
    header,sql=sql.split('create table public.school_exam_uploads (',1)
    assert 'ISOLATED_ONLY' in header and sql.rstrip().endswith('commit;')
    sql='create table public.school_exam_uploads ('+sql.rstrip()[:-7]
    for start in (' if p_filters is null',' select * into u from public.school_exam_uploads where id=p_id;'):
        assert sql.count(start)==1
        sql=sql.replace(start," if auth.uid() is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED'; end if;\n"+start)
    sql=sql.replace('not public.account_service_allowed()', 'public.account_service_allowed() is not true ')
    sql=sql.replace('case when p_public then not p_write','case when p_public then public.account_service_allowed() and not p_write')
    sql=sql.replace('to authenticated,anon;', 'to authenticated;')
    sql=sql.replace("if new.status='approved' and not exists", """if new.status='approved' and (new.synthetic or not new.technical_approved or not new.rights_approved
 or new.material_role='lesson' or not exists(select 1 from public.school_exam_assets where upload_id=new.id)
 or exists(select 1 from public.school_exam_assets where upload_id=new.id and
 (not validated or public_path is null or public_sha256 is null or public_mime is distinct from 'application/pdf' or public_page_count is null)))
 then raise exception 'NOT_PUBLISHABLE';end if;
 if new.status='approved' and not exists""")
    return """do $$ begin
 if to_regprocedure('public.account_service_allowed()') is null
 or exists(select 1 from storage.buckets where id like 'school-exam-%')
 or not (select relrowsecurity from pg_class where oid='storage.objects'::regclass)
 then raise exception 'PREFLIGHT_FAILED';end if;
end $$;
""" + sql + """
revoke execute on function public.school_exam_queue_erasure(),public.school_exam_index(),public.school_exam_check_publication(),public.school_result_cleanup() from public,anon,authenticated;
revoke execute on function public.school_exam_search(jsonb,boolean),public.school_exam_files(uuid),public.school_exam_begin_upload(uuid,jsonb,text,jsonb),public.school_exam_finish_upload(uuid),public.school_exam_withdraw(uuid,int),public.school_exam_request(uuid,int,text,text,uuid),public.school_exam_library() from public,anon;
notify pgrst,'reload schema';
"""


if __name__=='__main__':
    print(build())
