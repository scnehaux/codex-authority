# Governance 1.0.0 release notes

Governance 1.0.0 releases the Codex governance control plane at one exact source commit. Architecture admission stays closed: opening it is the first Phase 14 act, not part of this release.

## Release identity

- Source commit: `bbb8c69340e02ff95bb3aa3418a7d9187ec86ae3`, the exact head of Codex PR #63 that received the dedicated Authority App check.
- Source tree: `0f49c4c64103b0475c1dc315ee0172635ac6a943`. Codex #63 squash merged at `f54367bcc80ae630176be1002a027d0b8d1ff2d7` with this same tree.
- Release tag: `governance-v1.0.0`, pointing at the source commit.
- Manifest: [`governance-1.0.0.json`](governance-1.0.0.json), SHA-256 `455df6ebf3fee967b097f027cf041c5b85fdc5310997885cb91da7c6ce983c70`. It is canonical, compact JSON. Do not reformat it.
- Authority publication: check run [149156411382](https://github.com/scnehaux/codex/runs/149156411382), with the outcome retained at Authority revision `c20cfe27387068d3a2170919fd6775b9be1d2bf2` (#188).

## What the manifest binds

- All twelve required GDCs (GDC-000 to GDC-011): each is `approved` at `1.0.0`, recorded with its path and Git blob.
- Engine package `1.0.0`.
- Framework `scnehaux-codex` contract version `0.2.0` and ontology `1.0.0`, with contract, semantic and authority digests.
- Nine schema files, the reproducibility policy digest and the full toolchain pins.
- The control registry blob and its pending root-of-trust list, which is empty.
- The qualification and Authority check contexts, and the retained Authority publication record and identity.

## Readiness

- Control registry: 119 verified, 47 pending, 0 gap.
  - All 67 root-of-trust controls are verified.
  - All 14 governance-content controls are verified.
  - The 47 pending controls are all consumer-artifact rules owned by Phase 14 Architecture Re-Admission. They can only be exercised on admitted architecture.
- Qualification: clean-clone qualification of the source commit passed 1298 tests with 98.64% coverage (floor 95%), and the per-file coverage gate passed. The root-of-trust release criterion was reported as satisfied. All four GitHub checks on the source commit passed.

## Residual risks accepted for this release

1. **Single reviewer under the bootstrap exception (REC-13-003, GDC-003 §3.2).**
   - Codex has one administrator. Each of the twelve ARB approval records names the same person as author and approver, so no two-party review is proven, and SLSA Source Level 4 is not claimed.
   - The records make this visible; they do not prevent it.
   - The exception expires, and this risk must be reassessed, when the independent qualified reviewer count reaches 2.
2. **No pre-root qualification record (CTRL-GDC-000-026).**
   - No full qualification record exists from before the Genesis root, and none is claimed.
   - The control is verified as a compensating control, assessed in registry reconciliation 003: 54 of 56 first-parent `main` commits carry a successful Actions qualification. The two exceptions are the Genesis root and an accidental direct push, which was reverted 14 seconds later to the exact prior tree. Both predate the ruleset.
   - The owner accepted this risk when reconciliation 003 merged (ISO/IEC 27001 6.1.3 f).
3. **Unsigned manifest (REC-13-002).**
   - The manifest's integrity rests on protected repository history and Authority review.
   - This is SLSA Build L1 ("can be used to prevent mistakes but is trivial to bypass or forge"). No hosted signed provenance exists.
4. **Effective enforcement is not proven.** The publication record states `effective_enforcement_proven: false`. Provider enforcement is evidenced by recorded observations and negative fixtures, not by a continuous proof.
5. **Limits of the evidence (reconciliation 004).**
   - The regression run executes 197 of the 218 failure paths in `engine/control`; the other 21 are listed in the evidence.
   - Branch reachability, mutation testing and a production rule change are not claimed.

## Known follow-ups

- **Waiver audit:** the runtime defect with waiver date types, disclosed with GDC-010, must be fixed before architecture admission.
- **Framework contract version:** it remains `0.2.0`. A change to the framework contract is a governed change with its own version.

Releasing grants no standing publication capability and does not open architecture admission.
