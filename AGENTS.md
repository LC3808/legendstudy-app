# AGENTS.md — LegendStudy

This file defines the operating rules for all AI agents working on LegendStudy.

## 1. Project boundary

LegendStudy is a standalone project. It must remain completely separate from Muselry in code, database, Supabase project, OAuth configuration, bundle identifiers, secrets, wiki, CI/CD, and deployment.

Owner-approved source/pattern/test reuse from Muselry is allowed as an independently adapted copy (2026-12-12 decision in wiki/decisions.md). Muselry remains read-only; no runtime service, user data, credentials, configuration, or deployment is shared.

A simple WebView wrapper is not allowed. The app must be implemented as a real native mobile application experience.

## Official Wiki and release handoff

The canonical Wiki is `LC3808/legendstudy-app` **origin/main:wiki/**. Before using a task-branch copy, refresh/read the official main AGENTS, index and current-status (for example `git fetch origin main` then `git show origin/main:wiki/current-status.md`). Check the actual work branch/HEAD, last released source and unreleased candidate. If remote access fails, report freshness as NOT_TESTED; do not silently treat the task copy as official. Historical branches are not independent canonical Wikis. WEB agents read the same APP repository authority.

At closeout, selectively publish the task's implementation/test/source/deployment evidence, remaining work and next actions into official main Wiki, preserving other work. Run `python3 tool/check_wiki_handoff.py --official` from the official main checkout after push (an older task-branch checker is not a substitute); a task-branch commit alone is not official handoff completion. Official publication is not authorization to merge unreleased product code or deploy.

For APP releases distinguish IMPLEMENTED, TESTED, BUILT, UPLOADED, SUBMITTED, APPROVED and RELEASED per platform. Owner-handled uploads still require result confirmation: use RELEASE_CONFIRMATION_PENDING until verified. Record version/build, release date, source SHA, included features, evidence and last verification date in the existing release document. Use DEPLOYMENT_PENDING, APPROVAL_PENDING and NOT_TESTED for their specific unfinished scopes; keep existing DONE/PARTIAL/BLOCKED vocabulary for the overall task.

## 2. Canonical reading order

Before changing code, database schema, ingestion, build configuration, or product behavior, read in this order:

1. `AGENTS.md`
2. `wiki/index.md`
3. `wiki/current-status.md`
4. `wiki/decisions.md`
5. `wiki/product-scope.md`
6. All required documents in `wiki/index.md` Task Routing Map for the task domains
7. Actual repository code, Git state, and current DB/Supabase state

Wiki is not authoritative when contradicted by verified runtime/code/database state. If a mismatch is found, verify the actual state and update the wiki.

Before planning a feature/UX, search the entire Wiki for the same concept (including
Korean/English aliases). Reuse existing Owner decisions, rather than re-planning.
Search Wiki before asking the Owner to resend past conversations. If evidence
conflicts: verify code/runtime; implement missing valid Owner policy, correct stale
Wiki, or record an unresolved GAP. Never infer Production deployment from files.
Use this restore protocol at START, reference decisions DURING implementation,
and at END link new Owner decisions to their existing canonical decisions.
Keep current-status concise/current, log chronological, feature docs detailed.
Validate links and task routing as part of handoff, not merely "Wiki updated".
For Student/LAB/MY/Admissions/application/outcome/consulting/B2B/School Analytics,
admin or recommendation/prediction design, first read
`wiki/longitudinal-learning-admissions-data-strategy.md` and answer its seven
preservation-review questions before choosing storage or UPDATE semantics.
This is a design prerequisite, not authorization for new collection or deployment.
Run `python3 tool/check_wiki_handoff.py`; keep current-status under its 12 KB
restore budget, preserving historical evidence before moving it.

## 3. Agent roles

### Codex — main coder + implementation lead
- Primary implementation agent for Flutter, data, repositories, state and integration.
- Owns implementation, tests/builds and implementation of Claude UI specifications.
- Should prefer small, reviewable changes over broad speculative rewrites.

### Claude — UI/UX lead + support coder / code reviewer
- Leads app-wide UI/UX design, information architecture and screen hierarchy.
- Owns interaction flows and design-system refinement.
- Reviews Codex UI implementation; provides code review/support when needed.

### ChatGPT — planning / architecture / review
- Owns product planning, requirements clarification, architecture review, DB/API design review, task decomposition, QA strategy, and cross-agent coordination.
- May provide code or patches when useful, but is not the default main implementation agent.

### Manus — execution / operations support
- Supports repository edits, command execution, Git operations, builds, release/deployment operations, and other execution-heavy tasks.
- Supabase direct work is not the default.
- Direct Supabase work by Manus is allowed only when explicitly judged useful for a specific task.

### User — product owner / Supabase executor
- Final product and scope decisions belong to the user.
- By default, the user directly executes Supabase SQL/migrations/commits because this is faster and easier to verify.
- Agents should provide exact SQL, migration instructions, validation queries, and rollback notes when Supabase changes are required.

## 4. Supabase policy

Default flow:

1. Agent designs the change.
2. Agent provides exact SQL/migration and validation steps.
3. User applies the Supabase change directly.
4. Agent verifies reported results against expected outcomes.
5. Repository migration files and wiki are updated accordingly.

Never assume a migration is deployed because a file exists in Git.
Never assume production schema matches migration history without verification.

## 5. Security

Never commit secrets or credentials.

Forbidden examples:
- service-role keys
- OAuth client secrets
- Apple private keys
- keystores and signing files
- private API keys
- production passwords

Public client identifiers and publishable/anon keys may only be committed when their exposure model has been explicitly verified.

## 6. Wiki discipline

The official long-term knowledge base is the repository-local `wiki/` directory.

Do not create competing canonical status documents elsewhere.

`wiki/current-status.md` must describe current implementation status and next actions. Do not hard-code a commit hash as a permanent definition of current HEAD.

`wiki/decisions.md` is for durable architectural/product decisions only, not routine task logs.

`wiki/log.md` is chronological and concise.

## 7. Work completion rule

A development task is not complete until all applicable items are done:

- implementation complete
- tests/checks executed where possible
- actual code/DB state verified
- `wiki/current-status.md` updated
- `wiki/log.md` updated
- affected wiki documents updated
- unresolved risks or manual steps explicitly recorded

## 8. Current product principles

- `legendstudy.com` remains the existing public content source.
- Mobile app UX is native, not a WebView clone.
- Public learning materials should be accessible without forcing login where possible.
- Login is primarily for personalization such as saved items, history, profile, and sync.
- Initial ingestion should normalize existing LegendStudy content into app-friendly structured data instead of scraping the website during normal app runtime.

## Owner common development principles — 2026-12-12

Apply to meal community, 내신 LAB, 수능 LAB, 논술 LAB and future services: use common sense; keep interactions simple, intuitive, accurate and readable. Handle security and data complexity in the backend, keep the frontend simple, and minimize manual operational work. Reuse verified implementations. Avoid overdesign, redundant full reviews/tests and unnecessary intermediate approvals. Production, main integration and store approval gates remain explicit Owner decisions.
