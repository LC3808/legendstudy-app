# Admissions goals — isolated executable candidate

This package extends the existing university interest identity. It is not installed in production. Canonical product/status authority remains `origin/main:wiki/`; this file is the SQL execution contract.

## Preservation review

1. A goal is a Decision fact. `created_at` identifies first recording; every correction appends `recorded_at` and a revision. It is neither an application submission nor an admission outcome.
2. Each revision retains the exact catalog/source/year/campus/track/unit snapshot and existing interest ID. The engine separately returns immutable input/rule/source hashes and grade record revisions.
3. UPDATE advances only the goal head. Correction history remains immutable to clients. Explicit goal/parent-interest erasure removes its snapshots and receipt result bodies; opaque tombstones prevent delayed replay resurrection. Account deletion cascades all rows.
4. Existing `auth.users` and existing `student_target_universities` IDs remain authoritative. No parallel student/university directory, guessed identity, school cohort identity, or research identity is created.
5. Goals and saved next-semester/counterfactual assumptions are Decision; grades are existing Learning facts; Outcome/comparison/prediction are unavailable.
6. Owner RLS, `account_service_allowed`, no authenticated direct writes, request/CAS guards and user-delete cascades apply. Source metadata are public documents; no raw report, photo, PDF, raw OCR or new consent scope is persisted here.
7. Engine outputs are transient derived data, never written as actual grades. They include source stage, revisions, separate component/total/eligibility/CSAT status and reasons for missing official details. No probability is produced.

## Install and validate locally

Run `python3 -B supabase/candidates/internal_admissions_phase1/test_isolated.py`. It creates and destroys its own PostgreSQL17 database on an ephemeral loopback port, with synthetic identities only. **37 tests PASS**, including actual local grade SQL RPC → Python rule-engine integration. `test-result.json` records the scope and result.

For the existing local review server: after `internal_grades_phase1/fixture.sql` and `candidate.sql`, apply this directory's `fixture.sql`, `candidate.sql`, then `catalog_seed.sql`, then `scenario.sql`. The fixture creates minimal synthetic versions of pre-existing production dependencies and must NEVER be applied to a hosted database. The candidate itself does not replace existing interest/application functions or policies.

A future production migration needs a fresh schema/policy/trigger check, actual profiles/account-delete dependency check, approved retention handling, and deployment-specific HTTPS service authentication validation. Nothing here claims those scopes tested. Production rollback, if installed later, must export any requested user goal history first, then drop the added functions/triggers/tables in dependency order; it must not delete or recreate existing university interest/application rows. A production migration and destructive rollback are not executed by this package.

## RPC contract

- `internal_admissions_catalog()` → active catalog metadata array.
- `internal_admissions_goal_list()` → owner active goals array.
- `internal_admissions_goal_save(p_id uuid,p_expected int,p_request uuid,p_catalog_id uuid)` → `{id,revision,target_university_id,catalog_id,catalog}`.
- `internal_admissions_goal_remove(p_id uuid,p_expected int,p_request uuid)` → void/null.

Only `status='interested'` rows can be reused. Existing year/division/priority/source are not overwritten. An absent interest is inserted with `interested/my`, subject to the existing maximum5 distinct interested universities. A conflicting legacy application identity is `INTEREST_IDENTITY_CONFLICT`, not a status rewrite. A second campus of the same university shares the interest parent. Multiple different catalog scopes are independent goals; a duplicate active owner/catalog goal is rejected.

Same request/same payload returns the exact historical saved response after a later correction. Changed request payload is rejected. Same delete retries are harmless. Explicit erasure makes old saves `RECORD_DELETED`; deleting a goal leaves its general university interest intact. Catalog metadata are immutable; a correction requires a new catalog revision/ID. Operator revocation can change `active`, and the service refuses inactive sources.

## Remaining limits

No automatic source supersession monitor, admission-result dataset, official document authentication, production JWT/account-worker test, RLS performance benchmark or deployment is included. Synthetic tests prove behavior under the supplied minimal dependencies, not every historical production trigger.

## Saved targets (follow-up)

`scenario.sql` extends the **existing inactive `internal_grade_scenarios` head**. Its old empty `assumptions` placeholder is explicitly retired with `{}` constraint; typed values are stored only in append-only `internal_admissions_scenario_revisions`. Installation refuses unexpected legacy rows (`SCENARIO_LEGACY_ROWS_REQUIRE_MAPPING`) instead of interpreting or erasing them. No parallel scenario head/store is created.

- `internal_admissions_scenario_list(p_catalog_id uuid)` → owner active saved targets (one per catalog). Catalog ID is non-null.
- `internal_admissions_scenario_save(p_id uuid,p_expected int,p_request uuid,p_catalog_id uuid,p_payload jsonb)` → `{id,revision,catalog_id,catalog,payload,baseline_revisions,created_at,recorded_at}`.
- `internal_admissions_scenario_remove(p_id uuid,p_expected int,p_request uuid)` → void.

Payload is exactly `{title,scenario,csat}`. Only the nested `scenario`/`csat` may be JSON null; at least one is provided. Scenario is the existing engine's typed next-semester/counterfactual shape; CSAT is explicitly mock/scenario, never client-asserted official evidence. Raw OCR/photo/PDF fields and arbitrary extras are rejected. Baseline IDs/revisions are read by the server, not supplied by a client.

Existing identity, owner RLS, lifecycle `IS NOT TRUE` fail-closed guards, CAS and request receipts apply. Same retry returns its historical immutable revision. Explicit erase removes all payload revisions, retains only opaque SHA256 request tombstones, and blocks delayed resurrection. Goal/interest erasure removes its saved target; account deletion cascades. Actual grade tables are never updated. Restoring a target recomputes against **current** actual grades; baseline IDs alone do not recreate erased historical grade content. The UI warns when current baseline revisions changed. The saved assumptions are not frozen historical results.

Synthetic SQL tests cover independent-client restore, correction/history/replay, owner isolation/RLS, direct-write refusal, lifecycle false/null, singleton concurrent retry, deletion erasure, account/goal cleanup, strict typed fields, baseline provenance, and unchanged actual records. Hosted deployment remains pending.
