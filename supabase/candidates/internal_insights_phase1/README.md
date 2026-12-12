# Track C isolated candidate — 2026-12-12

IMPLEMENTED / TESTED with synthetic sources. Production DEPLOYMENT_PENDING; peer comparison remains OFF. No hosted query, migration, population import, cron, or real student analytics was performed. This is implementation evidence, not an alternative canonical Wiki.

## Existing sources and preservation review

1. Reuse existing study_sessions, immutable internal_grade_revisions, and mock_exam_result_snapshots; no duplicate event store or new personal-data collection.
2. Personal calculations carry asOfMs, expiresAtMs and personal_learning_v2. Peer publication records fixed period, created_at, policy_revision and fixed_peer_v1; source timestamps precede its explicit cutoff.
3. Source corrections/revisions remain in existing repositories. Derived publications freeze; grade revisions do not overwrite previous facts. Source deletion withdraws the affected released cohort instead of recomputing a difference.
4. Membership uses auth.users UUID with deletion cascade and owner index. There are no new external/pseudonymous identity joins.
5. Study observations (Learning), grade/official-basis scoring observations, rule suggestions (Decision) and actual admissions outcomes remain separate. Suggestions do not imply causal effects or acceptance predictions.
6. Auth/account_service_allowed gates, private RLS tables, immutable membership windows, minimum/quality suppression, and no public raw students preserve purpose and privacy. Comparison activation needs the existing Wiki privacy/statistical policy review.
7. Personal and peer summaries are derived. The account/source-delete path revokes frozen numerical output; missing/unsupported records never become actual zero study or a grade estimate.

Canonical threshold authority: longitudinal-learning-admissions-data-strategy.md keeps MINIMUM_COHORT_SIZE N TBD; APP82 study percentile min20 is an undeployed separate candidate. This implementation's floor30, 7 active days with at least10 logged minutes/day, and max12h/day are conservative **experimental technical limits**, not approved population policy. Client and database both default OFF. Policy minima cannot be lowered below bounds; a changed criterion requires an increasing policy revision. Current publications cannot silently use changed criteria.

## Personal calculation / UI

- LearningOverviewCard(repository:, preview:) reuses current study goal, existing remote range and completed local records. It exposes an explicit home refresh and refreshes local record timing after completion. Existing insight page refresh controls its shared as-of snapshot.
- KST today/current Monday week; previous week compared through the same elapsed point. Intervals union across sessions; conflicting duplicate IDs, invalid/future records excluded. Unrecorded periods and unsupported comparisons are NULL. Streak explicitly limited to the most recent30 days, retaining yesterday's streak while today is not yet recorded.
- Current daily_minutes/weekly_minutes from existing settings drive current-period goal rates. Percentage can exceed100 while progress indicator caps at100.
- Grade changes use existing server latest/prior term means, only complete same-scale rank5/rank9 groups. Weak-subject suggestions use the highest entered group average separately per scale and show recorded subject time, without inventing missing time.
- Mock changes use the existing server-owned result projection: first scoring attempt, exact confirmed grade, official_absolute or official_raw basis, same subject/grade/scale/method; estimated and self-entered actual grades are excluded. Conflicting duplicate exam grades and same-date ambiguity suppress comparison. If bounded pagination reaches105 records without exhaustion, changes are suppressed rather than presenting incomplete history as complete.
- Account A→B→A invalidation is sticky and discards delayed academic responses. Preview and synthetic tests query no production provider.

## Peer contract and privacy controls

`internal_learning_peer_summary()` takes **no arguments**. Authenticated callers get only their frozen cohort. Status disabled/not_published/suppressed returns NULL count, mean, median and cohort. `ready` returns coarse sample_count_bucket (tens), mean_weekly_minutes and median_weekly_minutes (nearest30 minutes), cohort definition, period/as_of/version metadata. LearningPeerRepository is disabled by default and guards owner before/after RPC.

Publisher is private/revoked to clients. Only completed, non-overlapping28-day KST windows anchored2026-01-05 are accepted. Public RPC only reads the latest closed window; no custom filter, arbitrary period, leave-one-out or historical selector is available. Cohorts separate academic grade, rank5/rank9 and weighted grade band, official mock subject/basis/grade band. Each user has one frozen membership per window. Grade context and official first-attempt mock metadata must exist before period start. Ambiguous latest grade scales, estimated grades and incomplete term means are excluded. Existing source timestamps/segments determine eligible logged time; interval union prevents duplicate-overlap inflation. Late-entered and future sessions do not enter that publication. Insufficient active days or excessive daily durations suppress the caller and exclude them from the numerical sample.

Membership, study/mock erasure/correction and grade deletion withdraw all affected cohort numbers. Account pending state is rechecked across members before output and withdraws the cohort; account deletion cascades membership. Frozen periods cannot republish after withdrawal. Publisher takes an exclusive advisory source lock; source mutation triggers take shared locks, allowing independent source writes while ensuring an erasure racing first publication withdraws its newly committed cohort. Policy changes invalidate current publication. These mitigate small-cell and repeated-difference attacks; **this is not differential privacy, an anonymization guarantee, consent authorization or population-representative validation**. No live activation is implemented.

## Verification and limits

Run `python3 supabase/candidates/internal_insights_phase1/run_local_tests.py`. It creates a disposable PostgreSQL17 cluster on127.0.0.1:55481, refuses an occupied port, applies synthetic existing-source fixtures plus candidates, then stops/removes it. `test-result.json`: **41 PASS**, including frozen publication, interval union, scale/mock-band separation, minimum and quality suppression, private access denial, no user IDs, pending/account/source deletion, policy revision protection, and real concurrent initial-publication/source-erasure serialization. No performance claim follows from this small synthetic dataset; owner/cohort FK lookup indexes are present.

Focused Flutter tests: internal_lab_batch_insights_test + internal_learning_overview_test + internal_lab_insights_ui_test: **20 PASS**. Focused analyzer: no issues. UI_RENDER font-backed synthetic UI suite: **5 PASS**, with360px and200% text screenshots in test/goldens/internal_lab/learning-overview-{360,200pct}.png. These are Flutter widget renders, not iOS/Android device evidence. No LLM, statistical efficacy, production population or hosted-schema deployment was validated. Existing live schema compatibility and privacy policy must be verified before any separate authorized deployment.
