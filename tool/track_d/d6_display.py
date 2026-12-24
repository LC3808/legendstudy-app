"""Add presentation metadata to the frozen D5-derived RPCs without replacing their guards."""
from d5 import once


def integrate(code):
    code=once(code,"jsonb_build_object('label',key,'value',value) order by key",
              "app96_private.d6_part(r,key,value) order by key")
    code=once(code,"v->>'exam_year' is distinct from '2025'",
              "v->>'exam_year' is distinct from ((r->>'year')::int-1)::text")
    code=once(code,"else (v->>'mean')::numeric end;",
              "when r->>'formula'='csat_profile' then (v->>(item->>'key'))::numeric else (v->>'mean')::numeric end;")
    code=once(code,"select jsonb_object_agg(key,value) from jsonb_each(case",
              """select jsonb_build_object('has_benchmarks',coalesce(jsonb_array_length(r->'benchmarks'),0)>0)
    ||jsonb_object_agg(key,value) from jsonb_each(case""")
    detail="app96_private.d6_public_rule(app96_private.d6_selected(rule,p_request->>'manual_unit'))"
    code=once(code,detail,"case when p_request->'summary'='true'::jsonb then app96_private.d6_summary(rule) else "+detail+" end")
    code=once(code,"and app96_private.d6_scope(rule,sc,un,tr,p_request->>'manual_unit')",
              "and (p_request->>'phase' is null or rule->>'phase'=p_request->>'phase')\n    and app96_private.d6_scope(rule,sc,un,tr,p_request->>'manual_unit')")
    chart="app96_private.d6_benchmarks(r,v,a,p_request->>'unit_id')"
    code=once(code,chart,"app96_private.d6_chart(r,"+chart+")")
    # Internal refresh signals never enter history or escape as a valid score.
    code=once(code,"if src is null then return null; end if;",
        """if src is null then return '{"pending_reason":"input"}'; end if;""")
    code=once(code,"if r->>'revision' is distinct from extra.revision or app96_private.d3_exam(u) is distinct from",
        """if r->>'revision' is distinct from extra.revision then return '{"pending_reason":"rule_changed"}'; end if;
   if app96_private.d3_exam(u) is distinct from""")
    code=once(code,"'token',extra.token) then return null; end if;",
              """'token',extra.token) then return '{"pending_reason":"grades_changed"}'; end if;""")
    code=once(code,"and a->'parts'='[]' then return null; end if;",
        """and a->'parts'='[]' then
   return jsonb_build_object('pending_reason',case when exists(
       select from jsonb_array_elements_text(a->'missing') m where
         m ~ '미확정|환산표|미공개|최종 반영 산식|전체 산식은 확인|대학에 확인|대학 확인이 필요|모집요강에서 확인') then 'official' else 'input' end);
 end if;""")
    code=once(code,"rec record; r jsonb; aux jsonb;","reason text; rec record; r jsonb; aux jsonb;")
    code=once(code,"a:=null;\n   if app96_private.d6_scope(rec.rule",
        "a:=null;reason:='rule_changed';\n   if app96_private.d6_scope(rec.rule")
    code=once(code,"rec.rule,rec.lookup,rec.inputs); end if;\n  exception when others then a:=null;",
        """rec.rule,rec.lookup,rec.inputs);
     reason:=a->>'pending_reason';
     if reason is not null then a:=null; end if;
   end if;
  exception
   when transaction_rollback or lock_not_available or insufficient_resources or connection_exception
    then a:=null; reason:='temporary';
   when others then a:=null; reason:='internal';""")
    return once(code,"'pending',a is null,'latest',a","'pending',a is null,'pending_reason',reason,'latest',a")
