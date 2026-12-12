-- NOT EXECUTED. Resume only after cause, function hashes and Owner scope verified.
begin;
grant execute on function public.list_own_wrong_notes(text,uuid,integer,integer,uuid,text,uuid,text) to authenticated;
grant execute on function public.set_wrong_note_review_state(uuid,integer,uuid,integer,text) to authenticated;
grant execute on function public.wrong_note_filter_options(uuid) to authenticated;
commit;
