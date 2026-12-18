begin;
-- Rollback copies live under the existing private bucket, without client ACLs.
create function public.school_exam_scan_erasure() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='UPDATE' and new.pages is not null then return new;end if;
 insert into public.school_exam_erasure_jobs(bucket,path)
 select 'school-exam-private',a#>>'{scanned,path}' from jsonb_array_elements(old.pages) a
 where a#>>'{scanned,path}' like 'scanned/%.pdf' on conflict do nothing;
 if tg_op='DELETE' then return old;end if;
 return new;
end $$;
revoke all on function public.school_exam_scan_erasure() from public,anon,authenticated;
create trigger school_scan_cleanup before delete or update of pages on public.school_exam_versions
for each row when (old.pages is not null) execute function public.school_exam_scan_erasure();
commit;
