-- APP93 production evidence only. Never replay as part of an installation.
begin;
update internal_lab_release.evidence set status='PASS_REAL',verified_at=now(),reference='APP93 74326bb0 / WEB 42031ec: Galaxy read by WEB, edit/delete, WEB insert/delete, iOS batch, JWT second member empty and scoped rollback' where check_name in ('grades.owner_isolation','grades.app_web');
update internal_lab_release.evidence set status='PASS_REAL',verified_at=now(),reference='APP93 74326bb0: 7 active catalog entries, Android and iOS goal save, list, remove' where check_name='targets.target_catalog';
update internal_lab_release.evidence set reference='Normal 14-day request 2026-12-16. Verify worker and FK erasure after 2026-12-30 19:58:48 KST.' where check_name in ('grades.account_erasure','targets.account_erasure') and status='NOT_TESTED';
select public.internal_lab_capabilities(),has_function_privilege('anon','public.internal_grade_save(uuid,integer,uuid,jsonb,jsonb)','EXECUTE') anon_write,has_table_privilege('authenticated','public.internal_grade_records','INSERT,UPDATE,DELETE') direct_write;
commit;
