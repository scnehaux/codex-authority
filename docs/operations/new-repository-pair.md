# New repository pair

What it takes to run the same governance system in a new pair of repositories, for example a clean `codex` and
`codex-authority` in another organisation once the framework is stable.

**Status: inventory, not yet drilled.** This is not a configuration change. Both repositories pin their identities
(repository names, App and installation IDs, ruleset IDs, commit SHAs) in code, tests, workflows and evidence, so a
new pair is a new genesis with its own evidence chain. The steps below are ordered and complete as far as the
15 December 2026 inventory goes; a sandbox drill must prove them before anyone relies on them.

## 1. What exists on GitHub today

### `scnehaux/codex`

| Item | Value |
| --- | --- |
| Visibility and merge | Public; delete branch on merge on; squash only, enforced by the ruleset |
| Ruleset `main-governance` (23193929) | Default branch: no deletion, no force push, linear history, squash only, 0 approvals while the GDC-003 bootstrap exception lasts, thread resolution, no bypass. Strict required checks: `Governance Qualification` (GitHub Actions, integration 15368) and `Codex Governance Authority` (the App, 4864946) |
| Ruleset `governance-release-tags` (29195837) | `refs/tags/governance-v*`: no deletion, no update, no force push, no bypass |
| Workflows | `governance.yml` (job `Governance Qualification`), `governance-evaluator.yml`, `local-app-tooling.yml`, `governance-release.yml` (manual dispatch) |
| CODEOWNERS | The owner account for every path |

The repository projection `governance/github/main-ruleset.json` lists only the `Governance Qualification` check. The
`Codex Governance Authority` check is bound separately (`governance/github/authority-binding.yaml`) and was added to
the production ruleset after the App existed. A new pair adds it at the same point (step 5).

### `scnehaux/codex-authority`

| Item | Value |
| --- | --- |
| Visibility and merge | Public; delete branch on merge on; squash only, enforced by the ruleset |
| Ruleset `authority-main-protection` (22679415) | Same branch rules; strict required checks `Authority Foundation` and `Secret Scan` (GitHub Actions, 15368). Projection: `governance/github-main-ruleset.json` |
| Workflows | `ci.yml` (`Authority Foundation`, `Windows Offline Preflight`), `secret-scan.yml` (TruffleHog, also weekly), `attested-handover.yml` (checks out a pinned Codex commit) |

### GitHub App `scnehaux-codex-authority`

| Setting | Value |
| --- | --- |
| IDs | App 4864946, client `Iv23li8znPY4yr7chvFD`, installation 159870521 |
| Repository permissions | Checks: read and write. Contents: read. Metadata: read. Pull requests: read. Nothing else: the publisher refuses any extra permission (`permissions-excess`) |
| Webhook | Not used: no events subscribed |
| Installation | Only on selected repositories: `codex` only. The publisher refuses "all repositories" |
| Key | One RSA private key, on the owner's laptop only ([workstation setup](workstation-setup.md), step 7) |

## 2. Identities to rebind

Each value below must change for a new pair. The lists come from a search of both repositories; implementation notes
and historical evidence are left as they are, because they describe the old pair.

| Identity | Codex | Authority |
| --- | --- | --- |
| Repository names | `engine/control/governance/release.py`; `governance/bootstrap-manifest.yaml`; `.github/workflows/governance-evaluator.yml`, `governance-release.yml`; `integrations/github-app-local/config.json`; `integrations/github-governance-evaluator/` (`runtime.py`, `evaluator.py`, `attested_runtime.py`, `promotion.json`, `runtime-promotion.json`, `examples/`) | `integrations/github-app-publisher/` (`config.json`, `publisher_contract.py`, `publisher_transport.py`, `controlled_publisher.py`); `src/codex_authority/` (`policy.py`, `publication.py`, `privileged.py`, `attested_contract.py`, `attested_handover.py`, `adapters/promoted_runtime.py`); `scripts/verify_*.py`, `prepare_provider_acceptance.py`; `governance/*.json`; `pyproject.toml`; `ops/_common.ps1`, `ops/cleanup_branches.py` |
| App, client and installation IDs | `governance/github/authority-binding.yaml`; `.github/workflows/governance-evaluator.yml`; `integrations/github-app-local/config.json` | `integrations/github-app-publisher/config.json`; `governance/publisher.json`; `publisher_contract.py`; `scripts/verify_publisher_proof.py` |
| GitHub Actions integration (15368) | `engine/adapters/scm/github.py`, `github_release.py`; `governance/github/main-ruleset.json`; `integrations/github-governance-evaluator/runtime.py` | `controlled_publisher.py`; `prepare_provider_acceptance.py` |
| Ruleset IDs | Documentation and evidence only | `scripts/verify_foundation.py` (22679415); `prepare_provider_acceptance.py` (23193929) |
| Pinned commits and blobs | `governance-evaluator.yml` (evaluator source commits) | `governance/attested-handover.json`, `runtime-adapter.json`, `attested_contract.py`, `attested-handover.yml`, `verify_publisher_proof.py`, foundation evidence |
| Owner account | `.github/CODEOWNERS` | `.github/CODEOWNERS`; ARB records take the login from `gh` |

Tests in both repositories assert many of these values; they change with the code.

## 3. Order of work

1. **Organisation and empty repositories.** Create the organisation, then both repositories empty and public, with
   "Automatically delete head branches" on.
2. **Codex genesis.** The first commit is the only change allowed outside a pull request (GDC-000 §2.6.2). It holds
   only the governance kernel listed in `governance/bootstrap-manifest.yaml`, with every GDC in `draft` at `0.x.x`,
   and it must pass local qualification before it is pushed. Rebind the Codex identities (section 2) in that kernel or
   in the first pull requests. Everything after the root commit goes through pull requests.
3. **Codex rulesets.** Create both rulesets from the projections, then record their IDs:

   ```powershell
   gh api -X POST repos/<org>/codex/rulesets --input governance/github/main-ruleset.json
   gh api -X POST repos/<org>/codex/rulesets --input governance/github/release-tags-ruleset.json
   ```

4. **GitHub App.** Organisation settings, Developer settings, GitHub Apps, New: the permissions above, webhook off,
   "Only on this account". Install it on the `codex` repository only. Generate the key and store it as in
   [workstation setup](workstation-setup.md), step 7. Record the App, client and installation IDs.
5. **Authority check on Codex.** Add `{"context": "Codex Governance Authority", "integration_id": <App ID>}` to the
   Codex main ruleset's required checks, and set `authority-binding.yaml` to the same App.
6. **Authority foundation.** Rebind the Authority identities (section 2), create its ruleset from
   `governance/github-main-ruleset.json`, and record the foundation evidence that `scripts/verify_foundation.py`
   checks (ruleset ID, first protected head, secret-scan run and check IDs).
7. **Runtime promotion and publisher.** Promote the Codex evaluator runtime and bind its five blobs and the publisher
   source, as implementation notes 0003 and 0008 describe, then disarm to the `disabled` state.
8. **Workstation.** [Workstation setup](workstation-setup.md) with the new names.
9. **First cycle.** One small Codex PR through the full [publication cycle](publication-cycle.md). Success: the App
   posts the check, the PR merges, the disarm retains the outcome.

## 4. Drill

Before a real move, run sections 3.1 to 3.9 in a free sandbox organisation with throwaway repository names, a
throwaway App and a second Windows account. Keep a log of every step this page did not describe, and of every pinned
value section 2 missed. The drill passes when step 9 succeeds; then fix this page and record the drill.

Collecting the identities in one configuration file per repository would turn most of section 2 into a single edit.
That is a code change in both repositories (Phase 14 backlog), worth doing before the drill.
