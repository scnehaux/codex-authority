# Governance 2.0.0 release manifest

Recorded: 2026-12-16 (Asia/Jakarta). Implementation-local, non-normative.

Retains the canonical Governance 2.0.0 release manifest and its release notes. The manifest was built by `python scripts/governance_release.py build` from a clean detached checkout of Codex `1a9bd4297bd8cefd526880f99e30f2ebd51418a7`, with `--authority-revision fa3e7c6f8f28e2b86b5e7e8d5f0a1010fa06b9f2` (#216, which retains the publication outcome for that head). The builder reported `release_metadata_bound` and `release_declared: false`. The file is copied byte for byte; SHA-256 `1702cbef78494b2c86d62477c17db52137f7c4d92fef68845ffdcaf0ec4f4519`.

Merging this record does not declare the release. Declaration follows, in this order:

1. `governance_release.py verify` against this merge commit and digest.
2. The owner dispatches **Governance Release Candidate** in Codex with the source commit, this merge commit, `2.0.0` and the digest.
3. The owner creates the tag `governance-v2.0.0` on the source commit and the GitHub release with these notes.
4. `verify --tag governance-v2.0.0` passes.

No standing publication capability, GDC approval or admission is granted.
