-- Stop client access first. Keep the ledger and account-deletion cascade intact.
begin;
revoke execute on function public.list_own_manual_scores(uuid),public.save_own_manual_scores(uuid,jsonb),public.delete_own_manual_score(uuid,uuid,int) from authenticated;
commit;
