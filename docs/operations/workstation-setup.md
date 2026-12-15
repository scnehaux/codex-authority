# Maintainer workstation setup

How to make a new Windows laptop (or a new user profile) able to maintain `scnehaux/codex` and run the publication
cycle for it. The GitHub side already exists: the two repositories, their rulesets and the GitHub App. To create a
new repository pair instead, read [new repository pair](new-repository-pair.md).

Allow about two hours, most of it for the Codex qualification run. Every step ends with a check; do not continue past
a check that fails.

## 1. Accounts and identity

1. Sign in to GitHub as the repository owner. The account must be an owner of the `scnehaux` organisation: rulesets,
   App settings and private keys need it.
2. Give the account a display name (GitHub, Settings, Public profile). `ops/arb.ps1` writes it into ARB records.
3. Commit email: use the GitHub account's own email address only, in both repositories. Never a work or other
   address: commit metadata is public and permanent.

## 2. Tools

| Tool | Version | Install (PowerShell) | Check |
| --- | --- | --- | --- |
| Git for Windows | 2.39 or later | `winget install Git.Git` | `git --version` |
| Python | 3.13 (CI pins 3.13.15) | `winget install Python.Python.3.13` | `python --version` |
| Node.js | 24 (CI pins 24.21.0) | `winget install OpenJS.NodeJS.LTS`, then check the major version | `node --version` |
| GNU Make | any | `choco install make` (needs Chocolatey) | `make --version` |
| GitHub CLI | 2.x | `winget install GitHub.cli` | `gh --version` |

If `gh` cannot go on `PATH`, unpack it anywhere and set `SCNEHAUX_GH` to the full path of `gh.exe` (see
[ops/README.md](../../ops/README.md)).

Allow local scripts once: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

Sign in the CLI: `gh auth login` (GitHub.com, HTTPS, sign in with a browser). Check with `gh auth status`: the token
needs the `repo`, `workflow` and `read:org` scopes. Git uses the same login for `git push`.

## 3. Clone both repositories side by side

The ops scripts find Codex as the sibling folder `codex` of `codex-authority`.

```powershell
$ROOT = "D:\work\architecture"     # any folder you choose
New-Item -ItemType Directory $ROOT -Force | Out-Null
Set-Location $ROOT
gh repo clone scnehaux/codex
gh repo clone scnehaux/codex-authority
foreach ($repo in "codex", "codex-authority") {
    git -C $repo config user.name "<your name>"
    git -C $repo config user.email "<your GitHub account email>"
}
```

Check: `git -C codex log -1 --format=%ae` and the same for `codex-authority` print a GitHub address.

## 4. Codex environment

```powershell
Set-Location "$ROOT\codex"
python -m pip install --require-hashes -r requirements-lock.txt
python -m pip install --no-build-isolation --no-deps -e ".[dev]"
npm ci --ignore-scripts --no-audit --no-fund
make install-hooks
```

Check (about ten minutes): `make governance-qualify` ends with `[PASS] full governance qualification regression` and
`root-of-trust release criterion: SATISFIED`. Partial test runs need `pytest --no-cov`; `make mutation-ci-check`
needs `$env:SCNEHAUX_MUTATION_BASE_REF` set to the `main` commit you compare against.

## 5. Authority environment

The Authority has no third-party dependencies outside the publisher.

```powershell
Set-Location "$ROOT\codex-authority"
python -I -B -m unittest discover -s tests -q
```

Check: `OK`. One test is skipped on Windows accounts that may not create symbolic links.

## 6. Publisher environment

The publisher runs from its own virtual environment with two pinned packages.

```powershell
python -m venv "$HOME\codex-app-local\.venv"
$PY = "$HOME\codex-app-local\.venv\Scripts\python.exe"
& $PY -m pip install -r "$ROOT\codex-authority\integrations\github-app-publisher\requirements.txt"
& $PY -c "import jwt, cryptography; print(jwt.__version__, cryptography.__version__)"
```

Check: the last line prints the versions pinned in that `requirements.txt` (today `2.13.0 50.0.1`). For another
location, set `SCNEHAUX_PUBLISHER_PYTHON`.

## 7. App private key

The publisher reads the App key from `%LOCALAPPDATA%\scnehaux-codex-authority\secrets\github-app.pem`. It must be
outside every Git checkout and every export, and it never goes into a repository, a chat or a ticket.

**Recovery is rotation, not restore.** No record pins the key's fingerprint, so a lost or exposed key is replaced, not
copied:

1. GitHub, organisation `scnehaux`, Settings, Developer settings, GitHub Apps, `scnehaux-codex-authority`, Private
   keys, **Generate a private key**. The browser downloads a `.pem` file.
2. Move it to the path above (create the `secrets` folder), named `github-app.pem`.
3. Delete the downloaded copy, and empty the recycle bin.
4. Back on the App page, delete every older key. A key that is not on this laptop should not exist.

Check the key without publishing anything: the Codex local App helper makes three read-only requests with it. Follow
"Export a reviewed revision" and the preflight command in
[`integrations/github-app-local/README.md`](https://github.com/scnehaux/codex/blob/main/integrations/github-app-local/README.md)
in Codex. Then, in `codex-authority`:

```powershell
python -I -B scripts/check_publisher_environment.py
```

Check: `"status": "pass"`.

## 8. Final checks

| Check | Command | Expected |
| --- | --- | --- |
| CLI signed in | `gh auth status` | Logged in; scopes include `repo`, `workflow`, `read:org` |
| Ops scripts find everything | `python -B ops/cleanup_branches.py codex` (in `codex-authority`) | A dry-run list, no error |
| Codex qualifies | `make governance-qualify` (in `codex`) | `[PASS]`, release criterion `SATISFIED` |
| Authority tests | `python -I -B -m unittest discover -s tests -q` | `OK` |
| Publisher ready | `scripts/check_publisher_environment.py` | `"status": "pass"` |
| Key works | Codex local App preflight | Three successful GET requests |

The workstation is ready. The first real use is the next Codex PR: follow [the publication cycle](publication-cycle.md).

## Rebuild drill

To prove this guide, run it on a second Windows user account on the same laptop (or a virtual machine) that has none
of the tools, folders or keys. Use a newly generated App key for the drill, skip step 7.4 so the working key stays
valid, and delete the drill key on the App page afterwards. Record any step
that needed more than this page says, and fix the page in the same pull request as the drill record.
