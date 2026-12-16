# Governance 2.0.0 release notes

Governance 2.0.0 releases the Codex governance control plane at one exact source commit. It is a major release: seven required GDCs move to `2.0.0`, so an artifact that conformed to Governance 1.0.0 can now fail. Architecture admission stays closed.

## Release identity

- Source commit: `1a9bd4297bd8cefd526880f99e30f2ebd51418a7`, the exact head of Codex PR #68 that received the dedicated Authority App check.
- Source tree: `401db126599dbebcf41c193c3bdae1067bfb7c50`. Codex #68 squash merged at `5c0bdbaae25b69c271fb520043ada10c69daffdd` with this same tree.
- Release tag: `governance-v2.0.0`, pointing at the source commit.
- Manifest: [`governance-2.0.0.json`](governance-2.0.0.json), SHA-256 `1702cbef78494b2c86d62477c17db52137f7c4d92fef68845ffdcaf0ec4f4519`. It is canonical, compact JSON. Do not reformat it.
- Authority publication: check run [153253048998](https://github.com/scnehaux/codex/runs/153253048998), with the outcome retained at Authority revision `fa3e7c6f8f28e2b86b5e7e8d5f0a1010fa06b9f2` (#216).

## Changes since Governance 1.0.0

| GDC | 1.0.0 release | 2.0.0 release | Codex PR | Change |
|---|---|---|---|---|
| GDC-000 | `1.0.0` | `2.0.0` | #68 | An active TDD needs an approved parent SAD; a PAD lists at least one SAD. |
| GDC-001 | `1.0.0` | `2.0.0` | #68 | §2.3.2 cites the exception ADR rule; ADRs are not versioned and their core sections are immutable. |
| GDC-003 | `1.0.0` | `2.0.0` | #67, #68 | `governance-v*` release tags must not be deleted or moved (1.1.0); STD has no `draft` state (2.0.0). |
| GDC-005 | `1.0.0` | `1.1.0` | #66 | Each GDC version bump is classed by conformance, aligned with Semantic Versioning 2.0.0. |
| GDC-007 | `1.0.0` | `2.0.0` | #68 | STD status is exactly `assessed`, `trial`, `adopted` or `hold`; `hold` is lowered to WARNING. |
| GDC-008 | `1.0.0` | `2.0.0` | #68 | PAD filenames are lowercase; an empty `fulfilled_by` is refused by the relationship contract. |
| GDC-010 | `1.0.0` | `2.0.0` | #65, #68 | Waiver expiry dates use the canonical date parser (1.0.1); accepted and rejected ADRs are immutable unless a commit declares `ADR-Editorial: <ADR id>` (2.0.0). |
| GDC-011 | `1.0.0` | `2.0.0` | #68 | A `draft` or `approved` TDD needs every parent SAD `approved`. |

GDC-002, GDC-004, GDC-006 and GDC-009 are unchanged at `1.0.0`. Each GDC change has an owner ARB record bound to its exact Codex head (Authority #193, #197, #202, #207 and #208).

## What the manifest binds

- All twelve required GDCs (GDC-000 to GDC-011), each `approved`, with its version, path and Git blob.
- Engine package `1.0.0`. The engine package version is independent of the Governance release version and is unchanged.
- Framework `scnehaux-codex` contract version `0.3.0` and relationship ontology `2.0.0`, with contract, semantic and authority digests. The framework carries a `breaking` migration rule from `0.2.0` / ontology `1.0.0` that requires an explicit transform; company packs must declare ontology `2.0.0` or later.
- Nine schema files, the reproducibility policy digest and the full toolchain pins.
- The control registry blob and its pending root-of-trust list, which is empty.
- The qualification and Authority check contexts, and the retained Authority publication record and identity.

## Readiness

- Control registry: 168 controls; 117 verified, 51 pending, 0 gap. Governance 1.0.0 had 166 controls; 119 verified and 47 pending.
  - All 68 root-of-trust controls are verified (67 at 1.0.0; `CTRL-GDC-003-020` added by #67).
  - All 14 governance-content controls are verified.
  - The 51 pending controls are all consumer-artifact rules owned by Phase 14 Architecture Re-Admission. Eight returned to pending in reconciliation 005 (#67) because their evidence did not check their obligation; one of them, `CTRL-GDC-007-008`, is verified again by #68.
- Qualification: local qualification of the Slice 14.4 change passed 1374 tests with 98.68% coverage (floor 95%), the per-file coverage gate passed and the root-of-trust release criterion was reported as satisfied. All four GitHub checks on the source commit passed. The Governance Release Candidate run re-qualifies the exact source commit.

## Residual risks accepted for this release

The five residual risks accepted for Governance 1.0.0 are unchanged:

1. **Single reviewer under the bootstrap exception (REC-13-003, GDC-003 §3.2).** Every ARB record for this release names the same person as author and approver, so no two-party review is proven, and SLSA Source Level 4 is not claimed. The exception expires, and this risk must be reassessed, when the independent qualified reviewer count reaches 2.
2. **No pre-root qualification record (CTRL-GDC-000-026).** The control remains a compensating control, as assessed in reconciliation 003.
3. **Unsigned manifest (REC-13-002).** Integrity rests on protected repository history and Authority review: SLSA Build L1. No hosted signed provenance exists.
4. **Effective enforcement is not proven.** The publication record states `effective_enforcement_proven: false`.
5. **Limits of the evidence (reconciliation 004).** Branch reachability, mutation testing and a production rule change are not claimed.

## Known follow-ups

- **Setup rebuild drill:** the setup guide (Authority #206) has not been rebuilt from a second workstation. The owner deferred this until a second device is available.
- **Identity configuration:** repository identities are pinned in many files. Moving them into one configuration file per repository is deferred to the next re-genesis.

Releasing grants no standing publication capability and does not open architecture admission.
