# Owner operation scripts

These scripts run the Codex publication cycle and routine maintenance from a maintainer workstation. They hold no
secrets and no workstation paths: `codex-authority` is the parent of this folder, and the Codex clone is its sibling
`codex` unless `SCNEHAUX_CODEX_DIR` names another folder. See
[workstation setup](../docs/operations/workstation-setup.md) for the tools they need and
[the publication cycle](../docs/operations/publication-cycle.md) for when to run each one.

| Script | Cycle step | Who runs it | What it does |
| --- | --- | --- | --- |
| `arb.ps1` | 0b | Owner only | Writes the ARB approval record for one GDC version at one exact Codex head and opens the PR |
| `attest.ps1` | 0 and 1 | Owner only | Checks the Codex PR (open, base current, CI green), writes the attestation and opens the PR |
| `permit.ps1` | 2 and 3 | Owner | Exports the attested runtime and issues the credential-free permit into fresh folders |
| `activate.ps1` | 4 | Owner only | Builds the 15-minute activation, validates it with the offline preview and opens the PR |
| `publish.ps1` | 5 | Owner only | Exports the activation revision and publishes the check once with the App key |
| `disarm.ps1` | 7 | Owner or assistant | Restores `disabled`, retains the published outcome and opens the PR |
| `runtime_export.py` | 2 | Anyone | Used by `permit.ps1`; writes the five pinned runtime blobs into a new folder |
| `disarm.py` | 7 | Called by `disarm.ps1` | Renames the disabled-config test, retains the outcome and writes the note |
| `cleanup_branches.py` | After merges | Anyone with `gh` | Deletes branches whose PR is merged at the branch tip (dry run without `--apply`) |

"Owner only" marks an approval (ARB record, attestation, activation) or a use of the App private key (publish). An
assistant may prepare facts and commands for these steps but must not run them.

## Settings

| Variable | Default | Meaning |
| --- | --- | --- |
| `SCNEHAUX_CODEX_DIR` | `..\codex` next to this repository | Codex clone |
| `SCNEHAUX_GH` | `gh` on `PATH`, then `%LOCALAPPDATA%\scnehaux-codex-authority\tools\**\gh.exe` | GitHub CLI |
| `SCNEHAUX_PUBLISHER_PYTHON` | `$HOME\codex-app-local\.venv\Scripts\python.exe` | Python with the pinned publisher dependencies |

The repository names `scnehaux/codex` and `scnehaux/codex-authority` are set once in `_common.ps1`. The Authority
source and the Codex engine pin the same names, so a different repository pair needs the rebinding described in
[new repository pair](../docs/operations/new-repository-pair.md).

All scripts stop at the first error. None of them deletes or overwrites evidence: permit, runtime and export folders
are always new.
