"""Owner operation scripts stay portable, secret-free and loadable by Windows PowerShell 5.1."""
from __future__ import annotations

from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
OPS = ROOT / "ops"
WORKSTATION_PATH = re.compile(r"(?i)\b[a-z]:[\\/]|/users/|/home/|ati-user")
SECRET_HINT = re.compile(r"(?i)\.pem\b|private[_ -]?key\s*=|BEGIN [A-Z ]*PRIVATE KEY|sk-ant-|ghp_|github_pat_")


class OpsScriptTests(unittest.TestCase):
    def files(self):
        found = sorted(p for p in OPS.iterdir() if p.is_file())
        self.assertTrue(found)
        return found

    def test_scripts_are_ascii_without_workstation_paths_or_secrets(self):
        for path in self.files():
            raw = path.read_bytes()
            with self.subTest(path=path.name):
                self.assertTrue(raw.isascii(), "Windows PowerShell 5.1 misreads non-ASCII without a BOM")
                text = raw.decode("ascii")
                self.assertIsNone(WORKSTATION_PATH.search(text))
                self.assertIsNone(SECRET_HINT.search(text))

    def test_python_scripts_compile(self):
        for path in OPS.glob("*.py"):
            with self.subTest(path=path.name):
                compile(path.read_text(encoding="ascii"), str(path), "exec")

    def test_powershell_scripts_load_the_shared_settings_and_stop_on_error(self):
        common = (OPS / "_common.ps1").read_text(encoding="ascii")
        self.assertIn('$ErrorActionPreference = "Stop"', common)
        # Run judges native tools by exit code only, so redirected stderr warnings cannot abort a cycle step.
        run = common[common.index("function Run {") :]
        run = run[: run.index("\n}\n")]
        self.assertIn('$ErrorActionPreference = "Continue"', run)
        self.assertIn("if ($LASTEXITCODE) { throw", run)
        for path in OPS.glob("*.ps1"):
            if path.name == "_common.ps1":
                continue
            with self.subTest(path=path.name):
                self.assertIn('. "$PSScriptRoot\\_common.ps1"', path.read_text(encoding="ascii"))

    def test_only_publish_uses_the_app_key_and_it_writes_once(self):
        for path in OPS.iterdir():
            text = path.read_text(encoding="ascii")
            with self.subTest(path=path.name):
                expected = 1 if path.name == "publish.ps1" else 0
                self.assertEqual(text.count("--write --confirm-repository"), expected)

    def test_readme_lists_every_script(self):
        readme = (OPS / "README.md").read_text(encoding="ascii")
        for path in self.files():
            if path.suffix in (".ps1", ".py") and path.name != "_common.ps1":
                with self.subTest(path=path.name):
                    self.assertIn(f"`{path.name}`", readme)


if __name__ == "__main__":
    unittest.main()
