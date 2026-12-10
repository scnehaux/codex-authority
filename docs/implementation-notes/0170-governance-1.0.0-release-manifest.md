# Governance 1.0.0 release manifest

Recorded: 2026-12-10 (Asia/Jakarta). Implementation-local, non-normative.

Retains the canonical Governance 1.0.0 release manifest and its release notes. The manifest was built by `python scripts/governance_release.py build` from a clean detached checkout of Codex `bbb8c69340e02ff95bb3aa3418a7d9187ec86ae3`, with `--authority-revision c20cfe27387068d3a2170919fd6775b9be1d2bf2` (#188, which retains the publication outcome for that head). The builder reported `release_metadata_bound` and `release_declared: false`. The file is copied byte for byte; SHA-256 `455df6ebf3fee967b097f027cf041c5b85fdc5310997885cb91da7c6ce983c70`.

Merging this record does not declare the release. Declaration follows, in this order:

1. `governance_release.py verify` against this merge commit and digest.
2. The owner dispatches **Governance Release Candidate** in Codex with the source commit, this merge commit, `1.0.0` and the digest.
3. The owner creates the tag `governance-v1.0.0` on the source commit and the GitHub release with these notes.
4. `verify --tag governance-v1.0.0` passes.

No standing publication capability, GDC approval or admission is granted.
