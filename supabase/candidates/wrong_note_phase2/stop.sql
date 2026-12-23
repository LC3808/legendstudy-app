-- NOT EXECUTED. Owner-approved non-destructive emergency stop only.
-- Also ship/serve WRONG_NOTE_ENABLED=false. Preserve records and retention trigger.
begin;
revoke execute on function public.list_own_wrong_notes(text,uuid,integer,integer,uuid,text,uuid,text) from authenticated;
revoke execute on function public.set_wrong_note_review_state(uuid,integer,uuid,integer,text) from authenticated;
revoke execute on function public.wrong_note_filter_options(uuid) from authenticated;
commit;
