# Codex publication cycle

Every pull request in `scnehaux/codex` needs the required check **Codex Governance Authority** before it can merge.
GitHub Actions never produces that check: only the dedicated GitHub App posts it, once per exact head, after the
cycle on this page. Until then the PR shows "Expected — Waiting for status to be reported". Every new commit on the PR
needs a new cycle.

The workstation must be set up first: [workstation setup](workstation-setup.md). The scripts are described in
[ops/README.md](../../ops/README.md).

## Why the cycle has this shape

No person, workflow or candidate PR can grant the check alone:

- The owner's approval of the exact head is an append-only **attestation** in this repository.
- A pinned, separately promoted Codex runtime evaluates the PR without credentials and issues a **permit**. Candidate
  code is never run.
- Only the App can post the check. Its key stays on the owner's laptop, and its publisher is switched on for one exact
  head for at most 15 minutes through a reviewed **activation** PR.
- After posting, the publisher revokes its token, and a **disarm** PR switches publication off and keeps the outcome
  as permanent evidence.

| Term | Meaning |
| --- | --- |
| Candidate | The Codex PR at one exact head SHA |
| ARB approval record | The owner's approval of a GDC version change: score, review date, review exception (`governance/arb-approvals/<GDC>-<version>-<head>.json`) |
| Attestation | The owner's approval to publish one head and its exact changed-file list (`governance/privileged-validations/<head>.json`) |
| Permit | `permit.json`, `evidence.json` and `receipt.json` from the credential-free evaluation, bound to the candidate and to this repository's `main` |
| Activation | `governance/controlled-publication.json` in `candidate-proof` state: one permit, a window of at most 900 seconds |
| Export | A copy of this repository's `main` rebuilt from Git blobs outside any checkout; the publisher runs only from an export |
| Journal | `publication-state\*.attempt.json` and `*.outcome.json` in the export, written before and after the single attempt |
| Disarm | `disabled` again, with the outcome retained at `governance/publications/<head>.json` |

## The cycle

Run the commands in Windows PowerShell from the `codex-authority` folder. `<N>` is the Codex PR number, `<slug>` a
short lowercase name for branches and notes, and `<head>` the full 40-character head SHA you reviewed.

| Step | Command | Result | Who |
| --- | --- | --- | --- |
| 0 | Review the Codex PR at `<head>`; wait for all its CI checks to pass | Decision | Owner |
| 0b | `.\ops\arb.ps1 -N <N> -Gdc GDC-XXX -Version X.Y.Z -HeadSha <head> -ReviewDate <YYYY-MM-DD> -Score "9/10" -Notes "..."` | ARB PR; merge it | Owner only, GDC version changes only |
| 1 | `.\ops\attest.ps1 -N <N> -Slug <slug> -ExpectedHead <head>` | Attestation PR; merge it | Owner only |
| 2 and 3 | `.\ops\permit.ps1 -N <N> -HeadSha <head>` | Prints `EVID=...` and `AUTH_REV=...` | Owner |
| 4 | `.\ops\activate.ps1 -N <N> -Slug <slug> -Evid <EVID> -AuthRev <AUTH_REV> -Summary "..."` | Activation PR; merge it at once | Owner only |
| 5 | `.\ops\publish.ps1 -N <N> -Evid <EVID>` | `"status": "published"` | Owner only |
| 6 | Squash merge the Codex PR | Codex `main` updated | Owner |
| 7 | `.\ops\disarm.ps1 -N <N> -Slug <slug>` | Disarm PR; merge it | Owner or assistant |
| After | `python -B ops/cleanup_branches.py codex-authority --apply` (and `codex`) | Merged branches removed | Anyone |

Steps 0 to 3 can wait. Steps 4 to 6 run back to back: the window is 15 minutes from step 4. Between the permit and
the activation, merge nothing in `codex-authority`: the permit is bound to its `main`.

### Step 0b: ARB approval record

A PR that changes a GDC version (or promotes a GDC to `approved`) changes the rules everyone follows. PLAN REC-13-003
requires the owner, acting as ARB, to record a written approval before the attestation, separate from it. While there
is one maintainer, author and approver are the same person; the record makes that visible.

- The PR description carries an author-proposed GDC-002 score sheet. Assess it yourself. The minimum is 9/10; explain
  any difference from the proposal in the notes.
- `-ReviewDate` is the UTC date of your review and must equal `last_reviewed` in the GDC at that head.
- The permit refuses a GDC version change without a matching record on `main`
  (`arb-approval-record-missing:<GDC>-<version>`).
- A new commit on the Codex PR needs a new record for the new head.

The version class follows GDC-005: Major when anything that conformed can fail to conform, or an obligation is
removed or lowered; Minor for new or reinterpreted content that everything conforming still meets; Patch when meaning
does not change. When two seem to apply, the higher one applies.

### What an assistant may do

An assistant (for example Claude Code) may review, prepare score sheets, facts and exact commands, and run the
credential-free steps: runtime export, previews, diagnostics and the disarm. It must not create ARB records,
attestations or activations (they are approvals), must not run `publish.ps1` or anything with the App key, and cannot
merge.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| Check stays "Waiting for status to be reported" | Cycle not done for the current head | Find the first missing step and continue |
| `attest.ps1`: "main has moved" | Codex `main` changed after the PR branched | Update the PR branch, wait for CI, start again |
| Permit: `arb-approval-record-missing` or `-invalid` | GDC version change without a valid record for this head | Run step 0b, merge it, run `permit.ps1` again |
| Permit: `arb-gate-codex-commit-missing` | The local Codex clone lacks the candidate base or head | Run `attest.ps1` again, or `git -C ..\codex fetch origin <head>` |
| Permit: other `blocked` reason | Attestation not merged, `main` not clean, or PR head changed | Recheck steps 0 and 1 |
| `activate.ps1`: "main moved since the permit" | Something merged after step 3 | Run `permit.ps1` again (it writes new folders) |
| Preview: `blocked` | Activation values do not match the permit | Do not push; read the error, fix, or start the step again |
| Preview: `ModuleNotFoundError: publisher_contract` | Publisher run with `python -I` | The scripts use `-E -s -B`; do not change that |
| Publisher: `activation-expired-or-early` | The window passed before publish | `disarm.ps1 -NoOutcome -Reason "window expired"`, then a new permit and activation |
| Publisher: `blocked` or `publication-stopped-reconcile-journal` | Failure during the attempt | Do not retry. Read the journal in the export. If no check was posted, disarm with `-NoOutcome` and run a fresh cycle |
| An activation merged with wrong values | Validation skipped | Disarm with `-NoOutcome`, then a new permit and activation |
| Codex PR gets a new commit | Head changed | Start again at step 0; close an unmerged attestation PR for the old head |
| `LF will be replaced by CRLF` | Windows working-copy notice | Ignore |

## Rules that never change

- One attestation per exact head. Never edit, rename or delete an attestation or an ARB record.
- One permit, one window, one publish. Never reuse a permit or a window, and never retry a publish blindly.
- The private key never goes into a repository, an export or a chat.
- Never imitate the check with a commit status or another App.
- Disarm after every activation, whatever happened.
- Keep the `$HOME\pr<N>*` folders: they are the local evidence trail.

## Worked examples

| Cycle | Records |
| --- | --- |
| Codex #67, GDC-003 1.1.0 (15 December 2026) | ARB #202, attestation #203, activation #204, check run 152337273111, Codex merge `202687b`, disarm #205 |
| Codex #48, GDC-000 (31 October 2026) | Attestation #119; wrong activation #120 and its disarm #121; activation #122; check run 124511720935; disarm #123; ARB record #124 written after the merge, which REC-13-003 now forbids |
