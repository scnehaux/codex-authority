"""Disarm body for ops/disarm.ps1: rename the disabled-config test, retain the outcome, write the note.

Runs in the codex-authority root after the disabled files were restored. Inputs come from environment variables set
by disarm.ps1 (PR_N, PR_HEAD, PR_EXPORT, PR_NOTE, PR_MERGE, PR_SLUG, PR_NO_OUTCOME, PR_REASON).
"""
import datetime
import glob
import json
import os
import pathlib
import re

e = os.environ
n, head, slug, note = e["PR_N"], e["PR_HEAD"], e["PR_SLUG"], e["PR_NOTE"]
codex_repo = e["SCNEHAUX_CODEX_REPO"]
cfg = json.loads(pathlib.Path("governance/controlled-publication.json").read_bytes())
assert cfg["state"] == "disabled" and cfg["activation"] is None, "restored config is not disabled"
test = pathlib.Path("tests/test_controlled_publication.py")
t, count = re.subn(rb"test_checked_in_config_is_disabled_after_pr\d+_\w+?\(",
                   f"test_checked_in_config_is_disabled_after_pr{n}_publication(".encode(), test.read_bytes())
assert count == 1, "disabled-config test not found exactly once"
test.write_bytes(t)
header = f"Recorded: {datetime.date.today()} (Asia/Jakarta). Implementation-local, non-normative.\n\n"

if e.get("PR_NO_OUTCOME"):
    text = (f"# Codex PR #{n}: {slug} publication disarm without publication\n\n{header}"
            f"No check was published for exact head `{head}`: {e['PR_REASON']}. No outcome is retained. The permit, "
            "evidence and receipt stay outside Git and are never reused; a new cycle needs a new permit and window.\n\n"
            "Restore disabled state and null activation. No standing publication capability, release, GDC approval or "
            "admission is granted.\n")
    pathlib.Path("docs/implementation-notes", note).write_bytes(text.encode())
    print("disarmed without outcome | note", note)
    raise SystemExit(0)

outcomes = glob.glob(os.path.join(e["PR_EXPORT"], "publication-state", "*.outcome.json"))
assert len(outcomes) == 1, f"expected one outcome journal, found {len(outcomes)}"
raw = pathlib.Path(outcomes[0]).read_bytes()
o = json.loads(raw)
assert o["candidate"]["head_sha"] == head and o["candidate"]["pull_request"] == int(n), "outcome is for another candidate"
assert o["status"] == "published" and o["token_revoked"] is True, f"status {o['status']}: do not retain, reconcile first"
target = pathlib.Path("governance/publications", head + ".json")
assert not target.exists(), "outcome already retained"
target.write_bytes(raw)
run = o["check_run_id"]
pathlib.Path("docs/implementation-notes", note).write_bytes((
    f"# Codex PR #{n}: {slug} publication disarm\n\n{header}"
    f"The dedicated App published exact-head success check [{run}](https://github.com/{codex_repo}/runs/{run}) "
    f"and revoked its installation token. The retained outcome is [the immutable candidate record](../../governance/publications/{head}.json), "
    "copied byte for byte from the sole durable journal outcome. The local attempt/outcome and permit/evidence/receipt stay outside Git "
    "and are never overwritten or replayed.\n\n"
    "Restore disabled state and null activation. No standing publication capability, release, GDC approval or admission is granted.\n\n"
    f"- Codex [#{n}](https://github.com/{codex_repo}/pull/{n}) squash merged at `{e['PR_MERGE']}`.\n"
    f"- Permit digest `{o['permit_digest']}`; activation digest `{o['activation_digest']}`.\n"
    "- Offline preview: `controlled_publication_preview`, `remote_mutations: 0`; one published attempt; `token_revoked: true`.\n"
).encode())
print("check run", run, "| retained", target, "| note", note)
