"""Build Owner SQL from the reviewed snapshot, never from arbitrary remote URLs."""
import csv, re
from pathlib import Path

root = Path(__file__).parent
old = root.parent / 'pdf_activation_20261113'
rows = list(csv.DictReader((root/'verified.csv').open()))
assert len(rows) == len({r['id'] for r in rows}) == 1425
def literal(s):
    return "'" + s.replace("'", "''") + "'"

def entry(r):
    title = re.sub(r'[^a-zA-Z0-9가-힣_() .-]', ' ', r['title']).strip()
    name = re.sub(r'(?i)[.]pdf$', '', title)[:115] + '_' + r['id'][:8] + '.pdf'
    assert re.fullmatch('[a-f0-9]{64}', r['sha256'])
    return '(' + ','.join(map(literal,[r['id'],r['source_resource_key'],name,r['sha256'],r['source_url'],r['post'],r['source_post_id'],r['source'],r['file_url'],r['resource_type'],r['year'],r['grade_level']])) + ')'

# One new file is on a legacy pilot post. Prevent v1 discovery even there.
legacy = (old/'baseline-apply.sql').read_text().split('create function public.resource_download_policy')[1].split('$$;')[0]
legacy = legacy.replace('where r.id=p_resource_id', "where p.owner_decision is distinct from 'owner_pdf_rolling_20261223' and r.id=p_resource_id")
assert 'is distinct from' in legacy
new = 'create or replace function public.resource_download_policy'+legacy+'$$;\n'+(root/'policy.sql').read_text()
(root/'apply.sql').write_text("""-- LegendStudy Owner only. Verified administered exams, 2024-26 snapshot.
begin;
set local lock_timeout='3s';
lock table material_download_private.permissions in share row exclusive mode;
do $$begin
 if (select md5(prosrc) from pg_proc where oid='public.resource_download_policy(uuid)'::regprocedure)
    is distinct from '701002dc275c7f8aac3a7d45886074c0'
 then raise exception 'Legacy policy drift'; end if;
end$$;
create temp table prior_grants on commit drop as
 select resource_id,public.resource_download_policy(resource_id) policy
 from (select distinct on(resource_id) resource_id,state from material_download_private.permissions
       order by resource_id,revision desc) p where state='ALLOWED';
create temp table batch(resource_id uuid primary key, sk text, filename text, digest text, url text, post uuid, source_id text, source text, file_url text, kind text, yr int, grade int) on commit drop;
insert into batch values
""" + ',\n'.join(map(entry,rows)) + """;
do $$ begin
 if exists(select from batch join material_download_private.permissions using(resource_id))
 then raise exception 'Existing permission or replay'; end if;
end $$;
""" + (root/'registry.sql').read_text() + """
alter table material_download_private.permissions drop constraint permissions_check;
alter table material_download_private.permissions add constraint permissions_check check(
 state not in ('ALLOWED','OFFICIAL_LINK') or
 (nullif(btrim(evidence_url),'') is not null and nullif(btrim(owner_decision),'') is not null and
 (nullif(btrim(rights_holder),'') is not null or (state='ALLOWED' and owner_decision in
 ('owner_download_activation_20261113','owner_pdf_rolling_20261223')))));
""" + new + """
insert into material_download_private.permissions(resource_id,source_resource_key,state,filename,sha256,evidence_url,owner_decision)
select resource_id,sk,'ALLOWED',filename,digest,url,'owner_pdf_rolling_20261223' from batch;
do $$ begin
 if (select count(*) from batch where public.resource_download_policy_v2(resource_id)->>'state'='ALLOWED')<>1425
 then raise exception 'Source, scope or policy mismatch'; end if;
 if (select count(*) from prior_grants)<>845
 or exists(select from prior_grants where public.resource_download_policy(resource_id) is distinct from policy
    or public.resource_download_policy_v2(resource_id) is distinct from policy)
 or exists(select from batch where public.resource_download_policy(resource_id)->>'state'='ALLOWED'
    or public.resource_download_policy_v2(resource_id)?'verified_pdf')
 then raise exception 'Legacy grants or public URL exposure changed'; end if;
end $$;
commit;
""")
