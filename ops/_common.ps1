# Shared settings for the owner operation scripts. Dot-source it first: . "$PSScriptRoot\_common.ps1"
# Nothing here is secret. Paths come from the script location or from environment variables, never from a
# particular laptop. See docs/operations/workstation-setup.md.
$ErrorActionPreference = "Stop"

function Run {
    param([scriptblock]$Block)
    # The exit code decides whether a native tool failed. Its stderr does not: in Windows PowerShell 5.1, when the
    # script's output is redirected, a git line-ending warning becomes an error record and "Stop" would abort here.
    $ErrorActionPreference = "Continue"
    & $Block
    if ($LASTEXITCODE) { throw "STOP: '$Block' failed ($LASTEXITCODE)" }
}

# Repository identities. The Authority source and the Codex engine pin the same names; changing them here alone
# does not move the system to another repository (docs/operations/new-repository-pair.md).
$CODEX_REPO = "scnehaux/codex"
$AUTH_REPO = "scnehaux/codex-authority"

# codex-authority is the parent of this ops folder; codex is its sibling unless SCNEHAUX_CODEX_DIR says otherwise.
$AUTH = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$CODEX = $env:SCNEHAUX_CODEX_DIR
if (-not $CODEX) { $CODEX = Join-Path (Split-Path $AUTH -Parent) "codex" }
if (-not (Test-Path (Join-Path $CODEX ".git"))) { throw "STOP: no Codex clone at $CODEX; clone it there or set SCNEHAUX_CODEX_DIR" }

# GitHub CLI: SCNEHAUX_GH, then gh on PATH, then an unpacked copy under the local authority tools folder.
$GH = $env:SCNEHAUX_GH
if (-not $GH) { $GH = (Get-Command gh -ErrorAction SilentlyContinue).Source }
if (-not $GH -and $env:LOCALAPPDATA) {
    $GH = Get-ChildItem (Join-Path $env:LOCALAPPDATA "scnehaux-codex-authority\tools") -Recurse -Filter gh.exe -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $GH) { throw "STOP: GitHub CLI not found; install it (winget install GitHub.cli) or set SCNEHAUX_GH" }

# Publisher Python: the virtual environment with the pinned publisher dependencies.
$PUBLISHER_PY = $env:SCNEHAUX_PUBLISHER_PYTHON
if (-not $PUBLISHER_PY) { $PUBLISHER_PY = Join-Path $HOME "codex-app-local\.venv\Scripts\python.exe" }

# Inline Python reads these instead of literal paths.
$env:SCNEHAUX_AUTH_DIR = $AUTH
$env:SCNEHAUX_CODEX_DIR = $CODEX
$env:SCNEHAUX_CODEX_REPO = $CODEX_REPO
$env:SCNEHAUX_AUTH_REPO = $AUTH_REPO

function Enter-CleanAuthorityMain {
    Set-Location $AUTH
    if (git status --porcelain) { throw "STOP: codex-authority working tree is not clean" }
    Run { git checkout -q main }
    Run { git pull -q --ff-only }
}

function Get-NextNoteNumber {
    $last = Get-ChildItem (Join-Path $AUTH "docs\implementation-notes") -Name | Where-Object { $_ -match '^\d{4}-' } |
        ForEach-Object { [int]$_.Substring(0, 4) } | Sort-Object | Select-Object -Last 1
    return $last + 1
}

function Get-Json {
    param([string[]]$GhArgs)
    $raw = & $GH @GhArgs
    if ($LASTEXITCODE) { throw "STOP: gh $($GhArgs -join ' ') failed ($LASTEXITCODE)" }
    return ($raw | Out-String) | ConvertFrom-Json
}
