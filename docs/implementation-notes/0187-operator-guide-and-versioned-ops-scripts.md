# Operator guide and versioned operation scripts

Recorded: 2026-12-15 (Asia/Jakarta). Implementation-local, non-normative.

The publication cycle ran from scripts kept only on the owner's laptop, with its runbook outside both repositories. A
lost laptop would have lost both. This change versions them:

- `ops/` holds the cycle scripts (`arb.ps1`, `attest.ps1`, `permit.ps1`, `activate.ps1`, `publish.ps1`,
  `disarm.ps1`) and two helpers (`runtime_export.py`, `cleanup_branches.py`). They take their paths from their own
  location and three optional environment variables, not from one laptop. They write the same records as the
  previous local scripts; the new `permit.ps1` and `disarm.ps1` wrap steps that were typed by hand, and `disarm.ps1`
  also handles a disarm without a publication.
- `tests/test_ops_scripts.py` keeps them ASCII (Windows PowerShell 5.1), free of workstation paths and key material,
  loading the shared settings, and lets only `publish.ps1` use the App key.
- `docs/operations/` holds the workstation setup, the publication cycle (successor to the local runbook verified on
  Codex #48), and an inventory for a new repository pair, which is not yet drilled.

Nothing in `ops/` is part of the publisher source pins, the runtime package or any activation; exports copy it like
any other file. No permit, activation, publication authority or key handling changes.
