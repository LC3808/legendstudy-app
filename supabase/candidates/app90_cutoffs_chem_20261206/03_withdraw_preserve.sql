-- Stop only this candidate set; preserve policy and derivation history.
begin;
set local lock_timeout='5s';set local statement_timeout='60s';
update public.mock_grade_policies set status='withdrawn',is_current=false where id in('29ec83dc-1b43-5085-a9e0-85d41701c2c2'::uuid,'c72e80ef-40ec-54e0-941f-8587e92bcffc'::uuid)and(status,is_current)is distinct from('withdrawn',false);
commit;
