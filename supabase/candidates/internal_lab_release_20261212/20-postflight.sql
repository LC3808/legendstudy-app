-- Initial-install / OFF-state verification; metadata only, no student rows.
do $$
declare r record;
begin
 if exists(select 1 from internal_lab_release.features where enabled) then raise exception 'EXPECTED_ALL_FEATURES_OFF';end if;
 if (select count(*) from internal_lab_release.features)<>5 then raise exception 'CAPABILITY_MANIFEST_MISMATCH';end if;
 for r in select p.oid,p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and internal_lab_release.feature_for(p.proname) is not null and p.proname<>'school_exam_object_allowed' loop
  if has_function_privilege('anon',r.oid,'EXECUTE') or has_function_privilege('authenticated',r.oid,'EXECUTE') then raise exception 'OFF_RPC_STILL_EXECUTABLE: %',r.proname;end if;
 end loop;
 for r in select c.oid,c.relname,c.relrowsecurity from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and internal_lab_release.feature_for(c.relname) is not null loop
  if not r.relrowsecurity then raise exception 'LAB_RLS_MISSING: %',r.relname;end if;
  if has_table_privilege('authenticated',r.oid,'SELECT,INSERT,UPDATE,DELETE') or has_table_privilege('anon',r.oid,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'OFF_TABLE_STILL_ACCESSIBLE: %',r.relname;end if;
 end loop;
 if (select count(*) from storage.buckets where id in ('school-exam-private','school-exam-public') and not public and file_size_limit=20971520)<>2 then raise exception 'PRIVATE_BUCKET_INVARIANT';end if;
 if not exists(select 1 from pg_policy where polname='internal_lab_storage_release_gate' and not polpermissive and polrelid='storage.objects'::regclass) then raise exception 'STORAGE_RESTRICTIVE_GATE_MISSING';end if;
end $$;
select public.internal_lab_capabilities();
