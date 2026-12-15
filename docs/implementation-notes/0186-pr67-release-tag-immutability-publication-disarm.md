# Codex PR #67: release-tag-immutability publication disarm

Recorded: 2026-12-15 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [152337273111](https://github.com/scnehaux/codex/runs/152337273111) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/26a72c05eb4a1c579352a60b85245a0efa7717fa.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#67](https://github.com/scnehaux/codex/pull/67) squash merged at `202687b55cb620704308ad1a362efc75b2f01fce`.
- Permit digest `1f7b6c530b0c5794ede9b3c4b13109d90383c11f04fc1148ad27d92600f0bc71`; activation digest `b67756154f820c193004e6ad2c56b3ccdcc2b522d58dbe41a5912cbb70f68b25`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
