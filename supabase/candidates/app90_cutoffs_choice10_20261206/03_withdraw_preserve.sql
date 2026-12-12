-- Stop only this candidate set; preserve policy and derivation history.
begin;
set local lock_timeout='5s';set local statement_timeout='60s';
update public.mock_grade_policies set status='withdrawn',is_current=false where id in('77bf0129-15df-5b2d-b9e3-093dd943b930'::uuid,'9ece19ec-ca02-57ea-b1aa-7e8476eea8d7'::uuid,'bac6df69-f44c-5e7f-8698-cdc8521210e3'::uuid,'6d28bdd4-f9d7-5c0e-bcb4-c912c5e40351'::uuid,'70c668e8-0480-58ba-926f-84271e67165c'::uuid,'3e4f39ca-f96f-5bb3-b886-6d5a1306b3f7'::uuid,'4d5ae292-67f1-5018-a231-9ec67c4b3de7'::uuid,'52868a40-cd67-5d02-9c1c-3e543623cd7a'::uuid,'2da98037-3189-50d7-9f17-b6c6c466c15e'::uuid,'b928770a-2b3a-53bf-a609-5fb1225d3ef7'::uuid)and(status,is_current)is distinct from('withdrawn',false);
commit;
