"""Publication cycle step 2: write the attested Codex runtime package into a fresh folder.

Usage: python -B ops/runtime_export.py <new-folder>
Reads the five pinned blobs named by governance/attested-handover.json on codex-authority origin/main from the local
Codex clone and checks each blob hash. Credential-free; anyone may run it.
"""
import hashlib
import json
import os
import pathlib
import subprocess
import sys

auth = pathlib.Path(os.environ.get("SCNEHAUX_AUTH_DIR") or pathlib.Path(__file__).resolve().parent.parent)
codex = pathlib.Path(os.environ.get("SCNEHAUX_CODEX_DIR") or auth.parent / "codex")
if len(sys.argv) != 2:
    sys.exit(__doc__)
handover = subprocess.check_output(["git", "-C", str(auth), "show", "origin/main:governance/attested-handover.json"])
package = json.loads(handover)["runtime_package"]
out = pathlib.Path(sys.argv[1])
out.mkdir(parents=True)  # fails if it exists: always a fresh folder
for name, blob in package["blobs"].items():
    data = subprocess.check_output(["git", "-C", str(codex), "cat-file", "blob", blob])
    assert hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest() == blob, name
    (out / name).write_bytes(data)
    print("OK", name)
