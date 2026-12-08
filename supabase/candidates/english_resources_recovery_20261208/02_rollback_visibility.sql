-- Emergency only. Preserve IDs and all existing records; hide only these two added links.
begin;
update public.resources set is_active=false where id in ('8e325062-9941-4cdf-91ea-e0abc7cd96ce','9e00efc8-ee5f-484e-b502-b4c85bc3592e') and source_resource_key in ('official-answer:3766d98776ca157241601459cbf0907fc209f6ec11564a00a59f94ed8b67bd2e','official-answer:d3b341db0bcc163d1e09507ec3c9c9f43aa055586d1e91f5639635d2eea9222d');
commit;
