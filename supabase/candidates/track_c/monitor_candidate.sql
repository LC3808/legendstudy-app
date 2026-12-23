-- Separately gated, never part of 02_install. No changes to the materials queue.
begin;
create table ingestion_ops.admissions_observations (
 source_id text not null, observed_at timestamptz not null,
 baseline text not null check (baseline ~ '^[0-9a-f]{64}$'),
 digest text not null check (digest ~ '^[0-9a-f]{64}$'),
 status text not null check (status in ('changed','failed','unchanged')),
 revision integer not null check (revision >= 0), next_due_at timestamptz not null,
 review_required boolean generated always as (status <> 'unchanged') stored,
 primary key(source_id, observed_at)
);
revoke all on ingestion_ops.admissions_observations from public, anon, authenticated;
grant select,insert on ingestion_ops.admissions_observations to legendstudy_material_sync;
commit;
