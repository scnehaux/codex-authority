# Codex PR #68: slice-13-5-review-design-decisions publication disarm

Recorded: 2026-12-16 (Asia/Jakarta). Implementation-local, non-normative.

The dedicated App published exact-head success check [153253048998](https://github.com/scnehaux/codex/runs/153253048998) and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/1a9bd4297bd8cefd526880f99e30f2ebd51418a7.json), copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git and are never overwritten or replayed.

Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.

- Codex [#68](https://github.com/scnehaux/codex/pull/68) squash merged at `5c0bdbaae25b69c271fb520043ada10c69daffdd`.
- Permit digest `e6d76e060d55fb3baab9591c1f29d563c1a513ff86a020e4304b2fdd3009dee7`; activation digest `e8fb4745cbf2944374b5715f0c4f7cfbc83a5701e84a2bc7a5757704ebead853`.
- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.
