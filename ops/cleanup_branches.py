"""Delete local and origin branches whose PR is merged and whose tip equals that PR's head.

Usage: python -B ops/cleanup_branches.py <codex|codex-authority> [--apply]   (a dry run without --apply)
Needs the GitHub CLI signed in (gh auth login). Branches with an open PR, without a PR, or with commits after the
merged head are kept.
"""
import os
import pathlib
import shutil
import subprocess
import sys

OWNER = "scnehaux"
if len(sys.argv) < 2 or sys.argv[1] not in ("codex", "codex-authority"):
    sys.exit(__doc__)
name, apply = sys.argv[1], "--apply" in sys.argv
auth = pathlib.Path(os.environ.get("SCNEHAUX_AUTH_DIR") or pathlib.Path(__file__).resolve().parent.parent)
path = auth if name == "codex-authority" else pathlib.Path(os.environ.get("SCNEHAUX_CODEX_DIR") or auth.parent / "codex")
gh = os.environ.get("SCNEHAUX_GH") or shutil.which("gh")
if not gh:
    sys.exit("GitHub CLI not found; install it or set SCNEHAUX_GH")

rows = subprocess.check_output(
    [gh, "api", "--paginate", f"repos/{OWNER}/{name}/pulls?state=all&per_page=100",
     "--jq", '.[] | [.head.ref, .head.sha, .state, (.merged_at != null), .number] | @tsv'], text=True)
by_ref = {}
for row in rows.splitlines():
    ref, sha, state, merged, number = row.split("\t")
    by_ref.setdefault(ref, []).append({"sha": sha, "open": state == "open", "merged": merged == "true", "number": number})


def git(*args):
    return subprocess.run(["git", "-C", str(path), *args], capture_output=True, text=True, check=True).stdout.strip()


git("fetch", "-q", "--prune", "origin")
current = git("rev-parse", "--abbrev-ref", "HEAD")
local = {}
for line in git("for-each-ref", "--format=%(objectname) %(refname:short)", "refs/heads").splitlines():
    sha, ref = line.split(" ", 1)
    local[ref] = sha
remote = {}
for line in git("for-each-ref", "--format=%(objectname) %(refname:short)", "refs/remotes/origin").splitlines():
    sha, ref = line.split(" ", 1)
    if ref not in ("origin/HEAD", "origin"):
        remote[ref.split("/", 1)[1]] = sha


def verdict(ref, sha):
    if ref == "main":
        return "keep", "main"
    prs = by_ref.get(ref, [])
    if any(p["open"] for p in prs):
        return "keep", "open PR #" + ",".join(p["number"] for p in prs if p["open"])
    merged = [p for p in prs if p["merged"] and p["sha"] == sha]
    if merged:
        return "delete", f"merged PR #{merged[0]['number']}"
    return "keep", "no merged PR with this exact tip" if prs else "no PR"


for kind, refs in (("local", local), ("origin", remote)):
    for ref, sha in sorted(refs.items()):
        action, why = verdict(ref, sha)
        if action == "delete" and kind == "local" and ref == current:
            action, why = "keep", "checked out"
        print(f"{action:6} {kind:6} {ref}  ({why})")
        if action == "delete" and apply:
            if kind == "local":
                git("branch", "-D", ref)
            else:
                git("push", "-q", "origin", "--delete", ref)
