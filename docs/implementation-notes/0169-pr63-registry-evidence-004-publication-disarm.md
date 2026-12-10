# Codex PR #63: registry-evidence-004 publication disarm

Recorded: 2026-12-10 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [149156411382](https://github.com/scnehaux/codex/runs/149156411382) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/bbb8c69340e02ff95bb3aa3418a7d9187ec86ae3.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#63](https://github.com/scnehaux/codex/pull/63) squash merged at `f54367bcc80ae630176be1002a027d0b8d1ff2d7`.
- Permit digest `964255aaef6ebe2f50a050eee10313c7ee5be1fed83e45e254a078ddeeb2a3e2`; activation digest `2c745f457153d1355b429ffc9c45f0ad07fb5bb8c2941aa8de3cc1af339878f9`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
