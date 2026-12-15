param(
    [Parameter(Mandatory = $true)][int]$N,
    [Parameter(Mandatory = $true)][ValidatePattern('^[0-9a-f]{40}$')][string]$HeadSha
)
# Publication cycle steps 2 and 3 (docs/operations/publication-cycle.md): export the attested runtime into a fresh
# folder and issue the credential-free permit into a fresh evidence folder. Run after the attestation is merged.
# Never reuse a permit: each run writes new folders ($HOME\prN, then $HOME\prN-2, ...).
. "$PSScriptRoot\_common.ps1"
Enter-CleanAuthorityMain
Run { python -I -B scripts/check_publisher_environment.py }

function New-FreshFolderPath([string]$Base) {
    $path = $Base; $i = 2
    while (Test-Path $path) { $path = "$Base-$i"; $i++ }
    return $path
}
$RUNTIME = New-FreshFolderPath (Join-Path $HOME "pr$N-runtime")
$EVID = New-FreshFolderPath (Join-Path $HOME "pr$N")
Run { python -B ops/runtime_export.py $RUNTIME }
New-Item -ItemType Directory $EVID | Out-Null
Run { python -I scripts/issue_controlled_permit.py --mode attested-v2 --runtime-dir $RUNTIME --pull-request $N --head-sha $HeadSha --evidence-out "$EVID\evidence.json" --receipt-out "$EVID\receipt.json" --permit-out "$EVID\permit.json" }
$AUTH_REV = git rev-parse HEAD
"EVID=$EVID"
"AUTH_REV=$AUTH_REV"
"Do not merge anything in codex-authority until the activation. Next: activate.ps1 -N $N -Slug <slug> -Evid `"$EVID`" -AuthRev $AUTH_REV -Summary `"<one line>`""
