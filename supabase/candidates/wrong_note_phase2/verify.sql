-- READ ONLY. Run only after a separately approved candidate installation.
-- Re-run dry_run.sql and compare all original attempt/answer/snapshot SHA256s.
select c.relname,c.relrowsecurity from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('wrong_note_review_events','wrong_note_preserved_answers','wrong_note_deletions');
select proname,pg_get_function_identity_arguments(oid) as arguments,prosecdef,proconfig,
 has_function_privilege('anon',oid,'EXECUTE') as anon_execute,
 has_function_privilege('authenticated',oid,'EXECUTE') as authenticated_execute
from pg_proc where pronamespace='public'::regnamespace and proname in ('list_own_wrong_notes','set_wrong_note_review_state','wrong_note_filter_options','wrong_note_preserve_deleted_attempt');
select count(*) as source_occurrences,count(distinct(user_id,answer_key_version_id,question_number)) as user_revision_items from public.wrong_note_source;
select 'review_events' as kind,count(*) from public.wrong_note_review_events union all select 'preserved_answers',count(*) from public.wrong_note_preserved_answers union all select 'deletions',count(*) from public.wrong_note_deletions;
select tgname,tgenabled from pg_trigger where tgrelid='public.mock_exam_attempts'::regclass and tgname='wrong_note_preserve';
-- Actor-level RLS/ACK tests must use authorized synthetic accounts in isolation;
-- no production student write or fake review is part of this verification.
