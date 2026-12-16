select relrowsecurity,has_table_privilege('authenticated',oid,'SELECT,INSERT,UPDATE,DELETE') direct_access
from pg_class where oid='public.manual_mock_scores'::regclass;
select proname,prosecdef,has_function_privilege('anon',oid,'EXECUTE') anonymous,
has_function_privilege('authenticated',oid,'EXECUTE') member from pg_proc
where pronamespace='public'::regnamespace and proname in ('list_own_manual_scores','save_own_manual_scores','delete_own_manual_score');
