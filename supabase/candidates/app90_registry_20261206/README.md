# APP90 missing-exam Registry candidate — NOT DEPLOYED

Four actual exams: 2026-10-20 national mock grades 1/2/3 and 2026-11-19 CSAT (academic year 2027). EBS exact exam+subject identifiers give 6+14+37+39=96 selectable subject identities, not 96 ready answer keys. Official source references and existing taxonomy are reused; 36 identities have no existing subject master and remain explicitly unmapped. No invented taxonomy, duplicate exam, answer key or grade is created.

The payload adds 2 source posts, 4 content items, 4 exam extensions, 96 exam-subject rows and 4 resources (110 rows). All public-capable rows are inactive. October PDFs are verified official answer/explanation bundles, not per-subject question files. The CSAT resource is only the official final-answer confirmation document; actual paper/answer files still require verification. These gaps are not hidden by registration.

## Owner sequence, only after separate approval

1. `00_preflight.sql`: save current exam/source matches and master rows. At initial installation matches must be empty. If rows already exist, compare exact candidate identity; do not force a different ID.
2. `01_install_inactive.sql`: atomic, short lock/statement limits, serializes competing exam registration, verifies/locks existing subject master identities, rejects changed candidate rows. Inserts only absent exact rows; no existing data UPDATE/DELETE, RPC, grant, RLS or Credit changes.
3. `02_validate.sql`: four exams/96 exact subject identities, all payload values and inactive status must match. No readiness or publication claim follows from this PASS.
4. `03_disable.sql`: non-destructive containment for this payload only. Preserves IDs, source records and user history. After containment, rerun install/validate only if the preserved payload remains exact; any later publication/content edits require explicit review rather than overwrite.

No activation SQL is supplied for incomplete materials. Use existing content/answer-key publication contracts after official source verification and separate approval.

## Reproduction

`python3 tool/build_app90_missing_registry.py` rebuilds the reviewed payload/SQL. `python3 tool/test_app90_registry_sql.py` runs a disposable local PostgreSQL database only. The latest `isolated_validation.json` records tests and limits. No production application or student mutation was performed. Exact official URLs/hash evidence is in `official_sources.json`; the 45-exam denominator and saved EBS responses are in `data/mock_expansion/app90_scope_20261206/`.
