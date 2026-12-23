# Codex PR #73: repository-config publication disarm

Recorded: 2026-12-23 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [158391106426](https://github.com/scnehaux/codex/runs/158391106426) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/fb63dc8582eed7362ab21ca6c23be71a4b158c89.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#73](https://github.com/scnehaux/codex/pull/73) squash merged at `68fd7a48528587e70523ecf38949eb7754a1f4c9`.
- Permit digest `91e7fe005f4b86c1b5ec54ecfcee835332022e1fd2e01092ebf2e12b270f4a7d`; activation digest `45b09f69dfb3e78ed6c4dcf7a73a312556392cd822396208659344a48b1cc31f`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
