-- Stop only this candidate set; preserve policy and derivation history.
begin;
set local lock_timeout='5s';set local statement_timeout='60s';
update public.mock_grade_policies set status='withdrawn',is_current=false where id in('6594a63c-76fb-5ea8-b4fe-f9dbf5e5178f'::uuid,'ef733652-25da-5da0-9d65-e5bb3d6d271b'::uuid,'33b795b9-1387-5c7e-95e0-9cb187d573a2'::uuid,'af6381a3-da3c-5d86-91e7-0eb81603671d'::uuid,'2828f14c-ff30-5bc8-9569-6a8bc529b5d0'::uuid,'d9156ff8-352e-5c91-a114-f3ab3bcb0493'::uuid,'6d83284b-e51b-5141-9b59-72a94cbbfbde'::uuid,'d55d88b2-e2d4-572e-9344-a6f383d953a9'::uuid,'2a16e01a-194a-54a3-b8e2-7f6e6507356a'::uuid,'dd520105-cede-566a-a6eb-94e7c2b40860'::uuid,'336bb3c3-84e3-5cc4-8451-bc0995189481'::uuid,'11046337-d48c-53b0-ad99-4696c380a15c'::uuid,'2008ce3a-7558-5cb2-b068-c5c2a82c1258'::uuid,'1b330c39-c988-55c9-b1ac-af4087cb0127'::uuid)and(status,is_current)is distinct from('withdrawn',false);
commit;
