# meal_community_20261212 — P0 fix (guest visibility)

Finding, reproduction and verdict: [Independent pre-release review — 20261212](../../../wiki/roadmap-monetization-and-in-app-learning.md#independent-pre-release-review--20261212).

`meal_private.visible` returned NULL instead of false for an unauthenticated caller, so the
PL/pgSQL `IF` guards in `meal_community` never raised `NOT_FOUND`. Guests reached `pending`
and `hidden` posts through `detail`, `comments` and `image`, and `meal-media`
(`verify_jwt = false`) served the photo bytes.

## Apply

The candidate is not installed in production, so the patch is the intended route.
From a checkout of `codex/meal-community-20261212` at `58008f25`:

    git apply --check supabase/candidates/meal_community_20261212_p0_visible_fix/0001-fix-meal-visible-null-guest-bypass.patch
    git apply supabase/candidates/meal_community_20261212_p0_visible_fix/0001-fix-meal-visible-null-guest-bypass.patch

It touches two files in `supabase/candidates/meal_community_20261212/`:

- `apply.sql` — null-safe `meal_private.visible`, plus `coalesce(...,false)` on the four
  call-site guards as defence in depth.
- `test_isolated.py` — 10 regression checks over guest x (pending, hidden, edited-pending)
  x (detail, comments, image). They fail on the unpatched schema.

`fix_visible.sql` is the contingency path for a database where `apply.sql` was already
installed. It is not needed for a clean install.

No product Dart code changes.

## Verified in an isolated PostgreSQL 17.11 cluster, 2026-12-12

| Suite | Before | After |
| --- | --- | --- |
| `test_isolated.py` | 65 PASS | **75 PASS** (+10 regression) |
| `test_block_contract.py` | 48 PASS | 48 PASS |
| `test_notifications.py` | 41 PASS | 41 PASS |
| `test_rollout.py` | 7 PASS | 7 PASS |

Guest `detail`/`comments`/`image` on pending, hidden and edited-pending posts all return
`NOT_FOUND` after the fix; `visible()` returns false rather than NULL. The new checks were
confirmed to fail against unpatched `apply.sql` before being accepted.
