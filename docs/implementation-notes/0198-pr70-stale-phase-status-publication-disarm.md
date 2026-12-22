# Codex PR #70: stale-phase-status publication disarm

Recorded: 2026-12-22 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [157440546828](https://github.com/scnehaux/codex/runs/157440546828) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/36df653d3a5aa462d8f1d18717963fc784358108.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#70](https://github.com/scnehaux/codex/pull/70) squash merged at `32bf6b24d5f0bc8679fb48df04e45f1b9ed0898d`.
- Permit digest `6ae004c46ab2de3e370f5b3ac7c70de83095f9aabd719724f8780fb5277eb901`; activation digest `806030ca09dbb06e3b6fc8f94102f16bdc97b067f190c5f5fcf7bc8797692cca`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
