# Codex PR #62: registry-evidence-003 publication disarm

Recorded: 2026-12-10 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [148900488818](https://github.com/scnehaux/codex/runs/148900488818) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/27ea9c743ee0882ec0dc5d7174b26a10cce74f13.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#62](https://github.com/scnehaux/codex/pull/62) squash merged at `85554fa90bc75349a640305ad3468fcd08246d9d`.
- Permit digest `71b25ad1a799d4a13c695b9ee5876cea858559dad1c85e975936c30300b5f174`; activation digest `bed7a3087a38e28b491c0796b4ffc091df727c8100752267044d73446d990958`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
