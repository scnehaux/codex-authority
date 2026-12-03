# Provider-negative observations 002 and Governance Qualification source binding

Recorded: 2026-12-03 (Asia/Jakarta). Implementation-local, non-normative.

## Scope and admission

Codex Slice 13.2 still has six pending repository-control roots (`CTRL-GDC-002-003`, `CTRL-GDC-003-004`, `-005`, `-006`,
`-010`, `-011`) and `CTRL-GDC-000-026`. Phase 10 ([0015](0015-provider-negative-observations.md)) left two gaps open:
a strict-check setting alone did not evidence rejection of an actual behind-main PR, and automatic source-branch deletion
was observed disabled. The owner approved new disposable synthetic fixtures under the same method as 0014/0015 and asked
to follow the recommended handling of the pre-root qualification record.

All fixture writes went through the operator's GitHub CLI login to a newly created public synthetic repository, checked by
name and numeric ID on every write. The production repository `scnehaux/codex` was read only by every program. No App key,
permit, attestation or publication activation was used. Each fixture was archived, not deleted.

## Observations

`provider-negative-002.json` summarises four runs; `provider-negative-002.responses.json` retains 225 intent/outcome
projections with GitHub request IDs; `provider-negative-002.programs.json` retains the exact operator programs.

| Mechanism | Negative | Positive / control |
| --- | --- | --- |
| Strict status checks (behind main) | A PR green on its exact head but behind `main` is refused (405). | Only `strict_required_status_checks_policy` changes to false; the same merge request for the same head succeeds (200). |
| Exact-head binding | After `update-branch` the new head has no status; merge is refused (405). | A success status on the new head lets the same PR merge. |
| Automatic head-branch deletion | — | With `delete_branch_on_merge: true` (copied from production), each merged head branch returns 404 afterwards. Production PR #61 shows `head_ref_deleted` three seconds after `merged`. |
| App-bound required check | A same-named success status posted by a user is refused: "was not set by the expected GitHub app" (405). | Only the `integration_id` is removed; the same merge succeeds (200). |

GitHub reports the behind-main refusal with the generic "is expected" message; the single-variable control, not the
message, establishes the cause.

## Production change by the owner

The `check-source` run showed that production `Governance Qualification` had no `integration_id`, so any actor with write
access could satisfy it with a commit status. On 2026-12-03 the owner bound it to GitHub Actions (integration 15368) in
ruleset `23193929`; no other field changed. The read-only run `production-after-binding` reads the ruleset and the
effective `main` rules back; the tests prove the change is exactly that one field.

## Main history (for `CTRL-GDC-000-026`)

Of 56 first-parent commits on `main`, 54 have a successful `Governance Qualification` run from GitHub Actions. The two
exceptions are the Genesis root (no CI existed before it) and `b2dd5ef`, an accidental direct push on 2026-09-09 whose run
was cancelled; `f4c9516` reverted it 14 seconds later to the exact prior tree and was qualified. These three commits are the
only ones without a merged pull request, and all predate the ruleset (created 2026-09-14).

## Claims and limits

`effective_enforcement_proven` and `full_mirror_equivalence_proven` stay false: fixtures replace App-bound checks with a
synthetic context, and no forbidden operation was attempted against production. Stale approval remains unproven. The
records are operator evidence, not a provider signature or an independent audit.

## Housekeeping

The PR #61 disarm note was written as `0160` (no slug or extension, and a number already used). It is renamed to
`0162-pr61-registry-evidence-002-publication-disarm.md` with unchanged content.
