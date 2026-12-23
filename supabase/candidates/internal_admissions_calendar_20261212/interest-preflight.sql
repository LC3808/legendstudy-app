-- Metadata only. Separate candidate; do not append to the LAB release bundle.
do $$begin
 if to_regprocedure('admissions_private.interest_calendar_enabled()') is not null then raise exception 'INTEREST_CALENDAR_ALREADY_INSTALLED';end if;
 if to_regclass('public.student_target_universities') is null then raise exception 'TARGET_DEPENDENCY_MISSING';end if;
 if not(select relrowsecurity from pg_class where oid='public.student_target_universities'::regclass) then raise exception 'TARGET_RLS_REQUIRED';end if;
 if md5(pg_get_functiondef('admissions_private.sync_owner(uuid)'::regprocedure))<>'4180f4e50cacf179e36466b08ddfa481' then raise exception 'CALENDAR_PREIMAGE_CHANGED: admissions_private.sync_owner(uuid)';end if;
 if md5(pg_get_functiondef('admissions_private.event_metadata(uuid,uuid)'::regprocedure))<>'10584e9eb972fac26aa3cf6c1e7e342a' then raise exception 'CALENDAR_PREIMAGE_CHANGED: admissions_private.event_metadata(uuid,uuid)';end if;
 if md5(pg_get_functiondef('public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)'::regprocedure))<>'140c93a464e4f50b059e6d15589aa981' then raise exception 'CALENDAR_PREIMAGE_CHANGED: public.admin_admission_schedule_save(uuid,integer,uuid,jsonb)';end if;
end $$;
