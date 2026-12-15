param(
    [Parameter(Mandatory = $true)][int]$N,
    [Parameter(Mandatory = $true)][ValidatePattern('^GDC-\d{3}$')][string]$Gdc,
    [Parameter(Mandatory = $true)][ValidatePattern('^[1-9]\d*\.\d+\.\d+$')][string]$Version,
    [Parameter(Mandatory = $true)][ValidatePattern('^[0-9a-f]{40}$')][string]$HeadSha,
    [Parameter(Mandatory = $true)][ValidatePattern('^\d{4}-\d{2}-\d{2}$')][string]$ReviewDate,
    [Parameter(Mandatory = $true)][ValidatePattern('^(9|10)/10$')][string]$Score,
    [Parameter(Mandatory = $true)][string]$Notes
)
# Publication cycle step 0b (docs/operations/publication-cycle.md): the owner, acting as ARB, records approval of one
# GDC version at one exact Codex head. Owner only: the owner sets the score and the notes. Stops at the first error.
. "$PSScriptRoot\_common.ps1"
if ($Notes -match '<') { throw "STOP: fill in the notes first" }

$me = Get-Json @("api", "user")
if (-not $me.name) { throw "STOP: set a display name on the GitHub account; the record names the approver" }
$pr = Get-Json @("pr", "view", "$N", "-R", $CODEX_REPO, "--json", "headRefOid,baseRefOid,state")
if ($pr.state -ne "OPEN" -or $pr.headRefOid -ne $HeadSha) { throw "STOP: Codex PR $N is not open at $HeadSha (head is $($pr.headRefOid))" }
Run { git -C $CODEX fetch -q origin $HeadSha }
$gdcPath = git -C $CODEX ls-tree --name-only $HeadSha governance/ | Where-Object { $_ -like "governance/$Gdc-*.md" }
if (-not $gdcPath) { throw "STOP: $Gdc not found at $HeadSha" }
$text = (git -C $CODEX show "$($HeadSha):$gdcPath") -join "`n"
if ($text -notmatch "(?m)^  version: $([regex]::Escape($Version))$") { throw "STOP: $Gdc at $HeadSha is not version $Version" }
if ($text -notmatch "(?m)^  last_reviewed: $ReviewDate$") { throw "STOP: $Gdc last_reviewed at $HeadSha is not $ReviewDate" }

Enter-CleanAuthorityMain
$BRANCH = "arb/$($Gdc.ToLower())-$Version-pr$N"
Run { git switch -q -c $BRANCH }
$env:ARB_GDC = $Gdc; $env:ARB_VERSION = $Version; $env:ARB_NAME = $me.name; $env:ARB_LOGIN = $me.login
$env:ARB_DATE = $ReviewDate; $env:ARB_SCORE = $Score; $env:ARB_NOTES = $Notes
$env:PR_N = "$N"; $env:PR_HEAD = $HeadSha; $env:PR_BASE = $pr.baseRefOid
$env:PR_NOTE = "{0:D4}-$($Gdc.ToLower())-$Version-arb-approval-record.md" -f (Get-NextNoteNumber)
@'
import datetime, json, os, pathlib
e = os.environ
rec = {
  "schema_version": 1, "kind": "codex-arb-approval-record", "decision": "approve",
  "approver": {"name": e["ARB_NAME"], "github": e["ARB_LOGIN"], "role": "repository owner acting as ARB (GDC-003 section 3.2)"},
  "subject": {"repository": e["SCNEHAUX_CODEX_REPO"], "pull_request": int(e["PR_N"]), "head_sha": e["PR_HEAD"],
              "base_sha": e["PR_BASE"], "document": e["ARB_GDC"], "version": e["ARB_VERSION"], "status": "approved"},
  "review": {"date": e["ARB_DATE"], "rubric": "GDC-002", "score": e["ARB_SCORE"], "notes": e["ARB_NOTES"]},
  "review_exception": {"status": "active-zero-mandatory-approvals", "reason": "fewer than 2 independent qualified reviewers",
                       "author_is_approver": True, "exit_condition": "independent qualified reviewer count reaches 2"},
}
p = pathlib.Path(f"governance/arb-approvals/{e['ARB_GDC']}-{e['ARB_VERSION']}-{e['PR_HEAD']}.json")
p.parent.mkdir(exist_ok=True)
assert not p.exists(), "a record for this exact head already exists"
p.write_bytes((json.dumps(rec, indent=2, sort_keys=True) + "\n").encode())
pathlib.Path("docs/implementation-notes", e["PR_NOTE"]).write_bytes((
  f"# {e['ARB_GDC']} {e['ARB_VERSION']} ARB approval record\n\n"
  f"Recorded: {datetime.date.today()} (Asia/Jakarta). Implementation-local, non-normative.\n\n"
  f"The owner, acting as ARB, approves {e['ARB_GDC']} `approved` / `{e['ARB_VERSION']}` at Codex PR #{e['PR_N']} exact head `{e['PR_HEAD']}` "
  f"with GDC-002 score {e['ARB_SCORE']}, reviewed on {e['ARB_DATE']}. The review bootstrap exception is active; author and approver are the same person. "
  f"It approves {e['ARB_GDC']} only, not other GDCs, Governance 1.0 or admission. Record: [{p.as_posix()}](../../{p.as_posix()}).\n").encode())
print("written", p)
'@ | python -
if ($LASTEXITCODE) { throw "STOP: record not written" }
Run { python -I -B -m unittest discover -s tests -q }
Run { git add governance/arb-approvals docs/implementation-notes }
Run { git commit -q -m "docs(authority): record owner ARB approval of $Gdc $Version" }
git log -1 --format="commit %h by %ae"
Run { git push -q -u origin $BRANCH }
Run { & $GH pr create -R $AUTH_REPO --base main --head $BRANCH --title "docs(authority): record owner ARB approval of $Gdc $Version" --body "Owner ARB approval record (REC-13-003, publication cycle step 0b) for $Gdc ``$Version`` at Codex PR #$N exact head ``$HeadSha``. GDC-002 score $Score, reviewed on $ReviewDate. The review bootstrap exception is active; author and approver are the same person. No publication cycle; approves $Gdc only." }
"Merge that PR after CI, then continue with attest.ps1."
