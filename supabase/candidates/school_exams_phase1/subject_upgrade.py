"""Render the member-only incremental change. Never rebuild existing tables."""
from member_release import build as member_sql

BASE = {
    'school_exam_search':'621e0f81daa1e379ebd27a3fec91317f',
    'school_exam_index':'7e0447b4868f27d868b7cce82286fbd8',
    'school_exam_request':'8237a9904bb6f8ad52719572d2a06cbb',
}


def build():
    source=member_sql()
    statements=[]
    for name in ['school_exam_subject_key', *BASE]:
        start=source.index('create function public.'+name+'(')
        end=source.index('$$;',start)+3
        statement=source[start:end]
        if name in BASE:
            statement=statement.replace('create function','create or replace function',1)
        else:
            statement+='\nrevoke all on function public.school_exam_subject_key(text) from public,anon,authenticated;'
        statements.append(statement)
    return '\n'.join(statements)


if __name__=='__main__':
    print('begin;\nset local lock_timeout=\'4s\';')
    for name,digest in BASE.items():
        print(f"""do $$ begin
 if (select md5(prosrc) from pg_proc where pronamespace='public'::regnamespace and proname='{name}')
 is distinct from '{digest}' then raise exception 'CHECK_BASE_{name}'; end if;
end $$;""")
    print(build())
    print("""do $$ begin
 if exists(select 1 from public.school_exam_registry where context->>'subject'
    is distinct from public.school_exam_subject_key(context->>'subject'))
 then raise exception 'REVIEW_EXISTING_ALIASES';end if;
 if has_function_privilege('anon','public.school_exam_search(jsonb,boolean)','execute')
 or has_function_privilege('authenticated','public.school_exam_subject_key(text)','execute')
 then raise exception 'CHECK_ACL';end if;
end $$;
notify pgrst,'reload schema';
commit;""")
