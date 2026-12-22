# Codex PR #72: installable-package publication disarm

Recorded: 2026-12-22 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [157699454508](https://github.com/scnehaux/codex/runs/157699454508) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/3517a7acdc1012a4b213aef5d744ecbdf564aff6.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#72](https://github.com/scnehaux/codex/pull/72) squash merged at `ceb57e484edadf48e74b1c0b19683e1f899d0e34`.
- Permit digest `c82989d709d478cc4e82dd22116c138d656c0b6a1b9761517980cc3b3d6ae5b7`; activation digest `42a5fbf8c047623cd453a4c9398036c6f8d2a66ba127038010b83421750cbde2`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
