-- Stop M9 only. Retain practice, progress, QA, original exams and erasure triggers.
begin;
revoke execute on function public.app96_m9(uuid,uuid,uuid,uuid,int,uuid,text),
 public.app96_m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int),
 public.app96_m9_pdf_allowed(uuid), app96_private.m9(uuid,uuid,uuid,uuid,int,uuid,text),
 app96_private.m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int),
 app96_private.m9_pdf(uuid) from public,anon,authenticated;
update app96_private.m9_tags set active=false where revision='m9-20261223.4' and active;
commit;
