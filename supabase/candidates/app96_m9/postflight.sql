do $post$
begin
 if exists(select from app96_private.qa)
 or (select count(*) from app96_private.m9_tags where active)<>4788
 or (select count(distinct id) from app96_private.m9_ready where revision='m9-20261223.2')<>4788
 or (select count(*) from app96_private.m9_ready)<>4788
 or (select encode(sha256(convert_to(string_agg(id::text||'|'||answer_type||'|'||
    array_to_string(accepted_answers,',')||'|'||(points*100)::int,E'\n' order by id),'UTF8')),'hex')
    from app96_private.m9_ready) is distinct from '7be63350a8396af64e72d0aae36a95a1e4c85769cf227e220008c44e6cb7cf4c'
 or (select count(*) from pg_class where relnamespace='app96_private'::regnamespace and
    relname in ('m9_actions','m9_sets','m9_tags','m9_practice') and relrowsecurity
    and not has_table_privilege('authenticated',oid,'select,insert,update,delete')
    and not has_table_privilege('anon',oid,'select,insert,update,delete'))<>4
 or (select count(*) from pg_proc where pronamespace='public'::regnamespace
     and proname in ('app96_m9','app96_m9_session','app96_m9_pdf_allowed') and not prosecdef
     and has_function_privilege('authenticated',oid,'execute')
     and not has_function_privilege('anon',oid,'execute'))<>3
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
     and tgname='app96_erase_m9' and tgenabled='O')
 then raise exception 'M9 scope, reference, trigger or access drift'; end if;
end $post$;
