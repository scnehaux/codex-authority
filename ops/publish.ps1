param(
    [Parameter(Mandatory = $true)][int]$N,
    [Parameter(Mandatory = $true)][string]$Evid,
    [ValidatePattern('^([0-9a-f]{40})?$')][string]$HeadSha = ""
)
# Publication cycle step 5 (docs/operations/publication-cycle.md): export the merged activation revision, preview,
# then publish ONCE with the App key. Owner only. Never run it a second time for the same activation: if --write does
# not print "published", stop and read the journal in the export's publication-state folder.
. "$PSScriptRoot\_common.ps1"
Enter-CleanAuthorityMain
$cfg = Get-Content governance\controlled-publication.json -Raw | ConvertFrom-Json
if (-not $cfg.activation -or $cfg.activation.candidate.pull_request -ne $N) {
    throw "STOP: main does not hold the activation for PR #$N (is the activation PR merged?)" }
if (-not $HeadSha) { $HeadSha = $cfg.activation.candidate.head_sha }
if ($cfg.activation.candidate.head_sha -ne $HeadSha) { throw "STOP: the activation is for head $($cfg.activation.candidate.head_sha)" }
$left = ([DateTime]::Parse($cfg.activation.expires_at).ToUniversalTime() - [DateTime]::UtcNow).TotalMinutes
if ($left -le 1) { throw "STOP: activation window has expired; do not publish. Run disarm.ps1 -NoOutcome." }
"window left: {0:N1} min" -f $left
if (-not (Test-Path $PUBLISHER_PY)) { throw "STOP: publisher Python not found at $PUBLISHER_PY; set SCNEHAUX_PUBLISHER_PYTHON" }

$REV = git rev-parse HEAD
$EXPORT = Join-Path $HOME "pr$N-publisher-$($REV.Substring(0,12))"
$env:PR_EXPORT = $EXPORT; $env:PR_REV = $REV
@'
import os, subprocess
from pathlib import Path
auth = os.environ["SCNEHAUX_AUTH_DIR"]
out, rev = Path(os.environ["PR_EXPORT"]), os.environ["PR_REV"]
out.mkdir()               # fails if it exists: never reuse an export
listing = subprocess.check_output(["git", "-C", auth, "ls-tree", "-r", "-z", rev], text=True)
for line in filter(None, listing.split("\0")):
    meta, path = line.split("\t", 1)
    mode, kind, blob = meta.split()
    if kind == "blob" and mode != "120000":
        target = out / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(subprocess.check_output(["git", "-C", auth, "cat-file", "blob", blob]))
(out / "publication-state").mkdir()
print("exported", rev[:12], "to", out)
'@ | python -
if ($LASTEXITCODE) { throw "STOP: export failed" }

$PUB = Join-Path $EXPORT "integrations\github-app-publisher\controlled_publisher.py"
$IN = @("--permit", "$Evid\permit.json", "--evidence", "$Evid\evidence.json", "--receipt", "$Evid\receipt.json")
$preview = & $PUBLISHER_PY -E -s -B $PUB @IN
if ($LASTEXITCODE) { throw "STOP: preview failed: $preview" }
$pv = ($preview | Out-String) | ConvertFrom-Json
if ($pv.status -ne "controlled_publication_preview" -or $pv.remote_mutations -ne 0) { throw "STOP: preview not clean: $preview" }
"preview OK"

# Publish once.
& $PUBLISHER_PY -E -s -B $PUB @IN --write --confirm-repository $CODEX_REPO --confirm-sha $HeadSha
"Exit=$LASTEXITCODE. If the status is 'published': merge https://github.com/$CODEX_REPO/pull/$N, then run disarm.ps1 -N $N -Slug <slug>. Otherwise: do NOT run this again; read $EXPORT\publication-state."
