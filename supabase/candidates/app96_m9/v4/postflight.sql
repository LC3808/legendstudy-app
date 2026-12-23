do $post$
begin
 if exists(select from app96_private.qa)
 or (select count(*) from app96_private.m9_links)<>@LINKS@
 or exists(select from app96_private.m9_links l
   join app96_private.m9_tags a on a.question_id=l.origin_id and a.revision=l.revision
   join app96_private.m9_tags b on b.question_id=l.dest_id and b.revision=l.revision
   where not app96_private.m9_playable(a.tag) or not app96_private.m9_playable(b.tag)
    or a.tag->>'subject'<>b.tag->>'subject' or a.tag->>'curriculum'<>b.tag->>'curriculum'
    or a.tag->>'exam_id'=b.tag->>'exam_id'
    or (l.tier='A' and a.tag->>'item_type'<>b.tag->>'item_type')
    or (l.tier='B' and a.tag->>'item_type'=b.tag->>'item_type'))
 or exists(select from (
   select distinct (tag->>'paper_id')::uuid rid from app96_private.m9_tags
   union select distinct (tag->>'solution_id')::uuid from app96_private.m9_tags
 ) docs where public.resource_download_policy_v2(rid)->>'state' is distinct from 'ALLOWED')
 or (select count(*) from app96_private.m9_tags where active)<>@COUNT@
 or (select count(distinct id) from app96_private.m9_ready where revision='m9-20261223.4')<>@COUNT@
 or (select count(*) from app96_private.m9_ready)<>@COUNT@
 or (select encode(sha256(convert_to(string_agg(id::text||'|'||answer_type||'|'||
    array_to_string(accepted_answers,',')||'|'||(points*100)::int,E'\n' order by id),'UTF8')),'hex')
    from app96_private.m9_ready) is distinct from '@DIGEST@'
 or (select count(*) from pg_class where relnamespace='app96_private'::regnamespace and
    relname in ('m9_actions','m9_sets','m9_tags','m9_practice','m9_links') and relrowsecurity
    and not has_table_privilege('authenticated',oid,'select,insert,update,delete')
    and not has_table_privilege('anon',oid,'select,insert,update,delete'))<>5
 or (select count(*) from pg_proc where pronamespace='public'::regnamespace
     and proname in ('app96_m9','app96_m9_session','app96_m9_pdf_allowed') and not prosecdef
     and has_function_privilege('authenticated',oid,'execute')
     and not has_function_privilege('anon',oid,'execute'))<>3
 or not exists(select from pg_trigger where tgrelid='public.account_deletion_requests'::regclass
     and tgname='app96_erase_m9' and tgenabled='O')
 then raise exception 'M9 scope, reference, trigger or access drift'; end if;
end $post$;
