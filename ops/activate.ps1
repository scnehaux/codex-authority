param(
    [Parameter(Mandatory = $true)][int]$N,
    [Parameter(Mandatory = $true)][ValidatePattern('^[a-z0-9-]+$')][string]$Slug,
    [Parameter(Mandatory = $true)][string]$Evid,
    [Parameter(Mandatory = $true)][ValidatePattern('^[0-9a-f]{40}$')][string]$AuthRev,
    [Parameter(Mandatory = $true)][string]$Summary
)
# Publication cycle step 4 (docs/operations/publication-cycle.md): build the 15-minute exact-head activation from the
# previous one, validate it with the offline preview, push it and open the PR. Owner only: an activation is an
# approval. The window starts when this runs: merge the PR and run publish.ps1 straight away.
. "$PSScriptRoot\_common.ps1"
Enter-CleanAuthorityMain
if ((git rev-parse HEAD) -ne $AuthRev) { throw "STOP: main moved since the permit ($AuthRev); run permit.ps1 again" }
$PREV = git log -2 --format=%H -- governance/controlled-publication.json | Select-Object -Last 1
git log -1 --format="previous activation: %h %s" $PREV
$BRANCH = "ops/pr$N-$Slug-activation"
Run { git switch -q -c $BRANCH }

$env:PR_PREV = $PREV; $env:PR_AUTH_REV = $AuthRev; $env:PR_EVID = $Evid; $env:PR_N = "$N"; $env:PR_SUMMARY = $Summary
$env:PR_NOTE = "{0:D4}-pr$N-$Slug-publication-activation.md" -f (Get-NextNoteNumber)
@'
import datetime, hashlib, json, os, re, subprocess
auth = os.environ["SCNEHAUX_AUTH_DIR"]
prev, rev, n = os.environ["PR_PREV"], os.environ["PR_AUTH_REV"], int(os.environ["PR_N"])
show = lambda spec: subprocess.check_output(["git", "-C", auth, "show", spec])
old = json.loads(show(f"{prev}:governance/controlled-publication.json"))["activation"]
assert old is not None, "previous activation commit has no activation"
raw = open(os.path.join(os.environ["PR_EVID"], "receipt.json"), "rb").read()
r = json.loads(raw)
assert r["source"]["authority_service_source_revision"] == rev, "permit was issued on a different main: reissue it"
assert r["candidate"]["pull_request"] == n, "receipt is for another PR"
src = show(f"{rev}:integrations/github-app-publisher/controlled_publisher.py").decode()
block = src[src.index("SOURCE_FILES = ("):src.index(")", src.index("SOURCE_FILES = ("))]
blobs = {f: subprocess.check_output(["git", "-C", auth, "rev-parse", f"{rev}:{f}"], text=True).strip()
         for f in re.findall(r'"([^"]+)"', block)}
handover = json.loads(show(f"{rev}:governance/attested-handover.json"))["runtime_package"]
blobs_same, runtime_same = blobs == old["publisher_source_blobs"], handover == old["runtime_package"]
print("publisher_source_blobs unchanged:", blobs_same)
print("runtime_package unchanged:      ", runtime_same)

now = datetime.datetime.now(datetime.timezone.utc).replace(microsecond=0)
fmt = lambda t: t.strftime("%Y-%m-%dT%H:%M:%SZ")
nb, ex = fmt(now), fmt(now + datetime.timedelta(minutes=15))
pairs = [(old["authority_service_source_revision"], rev), (old["publisher_source_revision"], rev),
         (old["candidate"]["head_sha"], r["candidate"]["head_sha"]), (old["candidate"]["base_sha"], r["candidate"]["base_sha"]),
         (old["permit_digest"], r["permit_digest"]), (old["evidence_sha256"], r["evidence_sha256"]),
         (old["receipt_sha256"], hashlib.sha256(raw).hexdigest()), (old["not_before"], nb), (old["expires_at"], ex)]
p = old["candidate"]["pull_request"]

cfg = json.loads(show(f"{prev}:governance/controlled-publication.json"))
a = cfg["activation"]
a.update(authority_service_source_revision=rev, publisher_source_revision=rev, permit_digest=r["permit_digest"],
         evidence_sha256=r["evidence_sha256"], receipt_sha256=hashlib.sha256(raw).hexdigest(), not_before=nb, expires_at=ex,
         publisher_source_blobs=blobs, runtime_package=handover)
a["candidate"] = dict(a["candidate"], pull_request=n, head_sha=r["candidate"]["head_sha"], base_sha=r["candidate"]["base_sha"])
assert a["candidate"]["repository"] == r["candidate"]["repository"] == os.environ["SCNEHAUX_CODEX_REPO"]
open(os.path.join(auth, "governance", "controlled-publication.json"), "wb").write((json.dumps(cfg, indent=2, sort_keys=True) + "\n").encode())

test = show(f"{prev}:tests/test_controlled_publication.py").decode()
for o, nw in pairs:
    test = test.replace(o, nw)
assert f"exact_pr{p}_activation" in test and f"'pull_request': {p}," in test, "unexpected previous test shape"
test = test.replace(f"exact_pr{p}_activation", f"exact_pr{n}_activation").replace(f"'pull_request': {p},", f"'pull_request': {n},")
open(os.path.join(auth, "tests", "test_controlled_publication.py"), "wb").write(test.encode())

unchanged = ("Publisher source blobs and runtime package are unchanged." if blobs_same and runtime_same
             else "Publisher source blobs or runtime package changed and were taken from the permit revision.")
c = a["candidate"]
open(os.path.join(auth, "docs", "implementation-notes", os.environ["PR_NOTE"]), "wb").write((
    f"# Codex PR #{n}: publication activation\n\n"
    f"Recorded: {datetime.date.today()} (Asia/Jakarta). Implementation-local, non-normative.\n\n"
    f"Fifteen-minute exact-head activation for Codex PR #{n} ({os.environ['PR_SUMMARY']}). "
    f"Head `{c['head_sha']}`, base `{c['base_sha']}`. Authority/publisher source `{rev}`. "
    f"Permit digest `{r['permit_digest']}`. Activation window: {nb} through {ex}. {unchanged}\n").encode())
print("activation window:", nb, "->", ex)
'@ | python -
if ($LASTEXITCODE) { throw "STOP: activation not written" }

Run { python -I -B -m unittest discover -s tests -p test_controlled_publication.py }
$preview = python -E -s -B integrations/github-app-publisher/controlled_publisher.py --permit "$Evid\permit.json" --evidence "$Evid\evidence.json" --receipt "$Evid\receipt.json"
if ($LASTEXITCODE) { throw "STOP: preview failed: $preview" }
$pv = ($preview | Out-String) | ConvertFrom-Json
if ($pv.status -ne "controlled_publication_preview" -or $pv.remote_mutations -ne 0) { throw "STOP: preview not clean: $preview" }
"preview OK: $($pv.status), remote_mutations=$($pv.remote_mutations)"

Run { git add governance/controlled-publication.json tests/test_controlled_publication.py docs/implementation-notes }
Run { git commit -q -m "feat(authority): activate publication for Codex PR $N" }
Run { git push -q -u origin $BRANCH }
Run { & $GH pr create -R $AUTH_REPO --base main --head $BRANCH --title "feat(authority): activate publication for Codex PR $N" --body "Fifteen-minute exact-head activation for Codex PR #$N ($Summary). Offline preview: controlled_publication_preview, remote_mutations 0. Merge immediately, then run publish.ps1." }
"MERGE NOW (15-minute window), then: publish.ps1 -N $N -Evid `"$Evid`""
