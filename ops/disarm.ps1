param(
    [Parameter(Mandatory = $true)][int]$N,
    [Parameter(Mandatory = $true)][ValidatePattern('^[a-z0-9-]+$')][string]$Slug,
    [switch]$NoOutcome,
    [string]$Reason = ""
)
# Publication cycle step 7 (docs/operations/publication-cycle.md): return publication to disabled after an activation,
# retain the published outcome byte for byte, and open the PR. Credential-free. Run it after every activation:
# after the Codex merge, or with -NoOutcome -Reason "..." when nothing was published (window expired, aborted).
. "$PSScriptRoot\_common.ps1"
if ($NoOutcome -and -not $Reason) { throw "STOP: -NoOutcome needs -Reason" }
Enter-CleanAuthorityMain
$cfg = Get-Content governance\controlled-publication.json -Raw | ConvertFrom-Json
if (-not $cfg.activation -or $cfg.activation.candidate.pull_request -ne $N) { throw "STOP: main does not hold the activation for PR #$N" }
$HEAD_SHA = $cfg.activation.candidate.head_sha
$history = @(git log -2 --format=%H -- governance/controlled-publication.json)
$ACTIVATION_REV = $history[0]; $PREV_DISARM = $history[1]
git log -1 --format="restoring disabled state from: %h %s" $PREV_DISARM

$MERGE = ""
$EXPORT = ""
if (-not $NoOutcome) {
    $pr = Get-Json @("pr", "view", "$N", "-R", $CODEX_REPO, "--json", "state,mergeCommit")
    if ($pr.state -ne "MERGED") { throw "STOP: Codex PR #$N is not merged yet (state $($pr.state))" }
    $MERGE = $pr.mergeCommit.oid
    $exports = @(Get-ChildItem $HOME -Directory -Filter "pr$N-publisher-*" | Where-Object {
        Test-Path (Join-Path $_.FullName "publication-state") })
    if ($exports.Count -ne 1) { throw "STOP: expected one export $HOME\pr$N-publisher-*, found $($exports.Count)" }
    $EXPORT = $exports[0].FullName
}

$BRANCH = "ops/pr$N-$Slug-disarm"
Run { git switch -q -c $BRANCH }
Run { git checkout $PREV_DISARM -- governance/controlled-publication.json tests/test_controlled_publication.py }
$NOTE = "{0:D4}-pr$N-$Slug-publication-disarm.md" -f (Get-NextNoteNumber)
$env:PR_N = "$N"; $env:PR_HEAD = $HEAD_SHA; $env:PR_EXPORT = $EXPORT; $env:PR_NOTE = $NOTE; $env:PR_MERGE = $MERGE
$env:PR_SLUG = $Slug; $env:PR_NO_OUTCOME = $(if ($NoOutcome) { "1" } else { "" }); $env:PR_REASON = $Reason
Run { python -B (Join-Path $PSScriptRoot "disarm.py") }
Run { python -I -B -m unittest discover -s tests -q }
Run { git add governance/controlled-publication.json tests/test_controlled_publication.py governance/publications docs/implementation-notes }
$title = if ($NoOutcome) { "test(authority): disarm publication for Codex PR $N" } else { "test(authority): retain Codex PR $N outcome and disarm publication" }
Run { git commit -q -m $title }
Run { git push -q -u origin $BRANCH }
$body = if ($NoOutcome) {
    "Disarm after the Codex PR #$N activation (``$($ACTIVATION_REV.Substring(0,7))``) without a publication: $Reason. Restores ``governance/controlled-publication.json`` to ``disabled`` with ``activation: null``; retains no outcome. Note $($NOTE.Substring(0,4))."
} else {
    "Disarm after Codex PR #$N (squash merged at ``$($MERGE.Substring(0,7))``). Restores ``governance/controlled-publication.json`` to ``disabled`` with ``activation: null`` and retains the sole published outcome byte for byte at ``governance/publications/$HEAD_SHA.json``. Note $($NOTE.Substring(0,4)). No standing publication capability, GDC approval or admission is granted."
}
Run { & $GH pr create -R $AUTH_REPO --base main --head $BRANCH --title $title --body $body }
if (git -C $CODEX rev-parse -q --verify "refs/remotes/pr/$N") { git -C $CODEX update-ref -d "refs/remotes/pr/$N" }
"Merge that PR after CI. The cycle is complete when main is disabled again."
