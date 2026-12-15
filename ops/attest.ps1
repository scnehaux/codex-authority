param(
    [Parameter(Mandatory = $true)][int]$N,
    [Parameter(Mandatory = $true)][ValidatePattern('^[a-z0-9-]+$')][string]$Slug,
    [Parameter(Mandatory = $true)][ValidatePattern('^[0-9a-f]{40}$')][string]$ExpectedHead
)
# Publication cycle steps 0 and 1 (docs/operations/publication-cycle.md): check one exact Codex PR head, then write
# its append-only attestation and open the PR. Owner only: an attestation is an approval. Stops at the first error.
. "$PSScriptRoot\_common.ps1"

# Step 0: facts
Run { git -C $CODEX fetch -q origin main "+refs/pull/$N/head:refs/remotes/pr/$N" }
Run { git -C $AUTH fetch -q origin }
$pr = Get-Json @("api", "repos/$CODEX_REPO/pulls/$N")
$HEAD_SHA = $pr.head.sha; $BASE_SHA = $pr.base.sha
if ($pr.state -ne "open" -or $pr.draft -or $pr.base.ref -ne "main") { throw "STOP: PR is not open/ready against main" }
if ($HEAD_SHA -ne $ExpectedHead) { throw "STOP: PR head $HEAD_SHA is not the reviewed head $ExpectedHead" }
if ($HEAD_SHA -ne (git -C $CODEX rev-parse "pr/$N")) { throw "STOP: local pr/$N differs from the API head" }
if ($BASE_SHA -ne (git -C $CODEX rev-parse origin/main)) { throw "STOP: main has moved; update the PR branch first" }
$runs = (Get-Json @("api", "repos/$CODEX_REPO/commits/$HEAD_SHA/check-runs")).check_runs |
    Where-Object { $_.name -ne "Codex Governance Authority" }
$bad = $runs | Where-Object { $_.conclusion -ne "success" }
if (-not $runs -or $bad) { throw "STOP: CI not green: $($bad.name -join ', ')" }
$env:PR_FILES = (git -C $CODEX diff --name-only "$BASE_SHA...$HEAD_SHA") -join "`n"
"PR #$N head=$HEAD_SHA base=$BASE_SHA; CI green ($(@($runs).Count) checks)"

# Step 1: attestation
Enter-CleanAuthorityMain
$BRANCH = "attest/pr$N-$Slug"
Run { git switch -q -c $BRANCH }
$env:PR_N = "$N"; $env:PR_HEAD = $HEAD_SHA; $env:PR_BASE = $BASE_SHA
$env:PR_NOTE = "{0:D4}-pr$N-$Slug-attestation.md" -f (Get-NextNoteNumber)
@'
import datetime, json, os, pathlib
e = os.environ
n, head, base = int(e["PR_N"]), e["PR_HEAD"], e["PR_BASE"]
files = sorted(f for f in e["PR_FILES"].split("\n") if f)
d = {"authority": {"default_branch": "main", "mode": "privileged-explicit", "repository": e["SCNEHAUX_AUTH_REPO"]},
     "candidate": {"base_sha": base, "changed_files": files, "head_sha": head, "pull_request": n,
                   "repository": e["SCNEHAUX_CODEX_REPO"]},
     "claims": {"candidate_code_executed": False, "credentials_used": False, "exact_candidate_binding": True},
     "contract_version": 1, "decision": "pass", "kind": "codex-privileged-validation-attestation",
     "scope": "protected-governance-maintenance"}
target = pathlib.Path(f"governance/privileged-validations/{head}.json")
assert not target.exists(), "attestation already exists; attestations are append-only"
target.write_bytes((json.dumps(d, indent=2, sort_keys=True) + "\n").encode())
pathlib.Path("docs/implementation-notes", e["PR_NOTE"]).write_bytes((
    f"# Codex PR #{n}: privileged attestation\n\n"
    f"Recorded: {datetime.date.today()} (Asia/Jakarta). Implementation-local, non-normative.\n\n"
    f"This append-only record attests exact Codex PR #{n} at head `{head}`, base `{base}`, "
    f"and its complete {len(files)}-path changed-file manifest. Candidate code was not executed "
    "and no publisher credential was used. It grants no publication capability, GDC approval or admission.\n").encode())
print(f"{len(files)} files:", *files, sep="\n  ")
'@ | python -
if ($LASTEXITCODE) { throw "STOP: attestation not written" }

Run { git add governance/privileged-validations docs/implementation-notes }
Run { git commit -q -m "test(authority): attest Codex PR $N $Slug" }
Run { git push -q -u origin $BRANCH }
Run { & $GH pr create -R $AUTH_REPO --base main --head $BRANCH --title "test(authority): attest Codex PR $N $Slug" --body "Append-only privileged attestation for Codex PR #$N at exact head ``$HEAD_SHA`` (publication cycle step 1). Candidate code was not executed and no publisher credential was used." }
"Merge that PR after CI, then run the runtime export and the permit (publication cycle steps 2 and 3)."
