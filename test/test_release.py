"""Offline release workflow tests. Azure, curl, and sleep are simulated; no network calls."""
import os
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
RELEASE = "a" * 40 + "-123-1"
IMAGE = "acrmock.azurecr.io/demo@sha256:" + "b" * 64

class ReleaseTests(unittest.TestCase):
    def run_release(self, fail):
        with tempfile.TemporaryDirectory() as tmp:
            d = pathlib.Path(tmp)
            (d / "state").write_text("bootstrap")
            commands = {
                "az": """#!/usr/bin/env bash
set -eu
case "$*" in
  *"containerapp show"*ingress.fqdn*) echo lab.example.test ;;
  *"containerapp show"*containers*) echo acrmock.azurecr.io/demo:bootstrap ;;
  *"containerapp update"*"demo:bootstrap"*) echo bootstrap > "$STATE" ;;
  *"containerapp update"*sha256:*) if [[ "$FAIL" == 1 ]]; then echo bad > "$STATE"; else echo "$RELEASE" > "$STATE"; fi ;;
  *) exit 1 ;;
esac
""",
                "curl": """#!/usr/bin/env bash
set -eu
current=$(cat "$STATE")
case "${*: -1}" in
  */api/healthz) [[ "$current" != bad ]] && echo '{"status":"ok"}' ;;
  */api/version) printf '{"version":"%s"}\n' "$current" ;;
  *) exit 1 ;;
esac
""",
                "sleep": "#!/usr/bin/env bash\nexit 0\n",
            }
            for name, command in commands.items():
                f = d / name
                f.write_text(command)
                f.chmod(0o700)
            env = dict(os.environ, PATH=f"{d}:{os.environ['PATH']}", STATE=str(d/"state"),
                       FAIL=str(int(fail)), RELEASE=RELEASE, AZURE_RG="rg-azdevops-mock",
                       CONTAINER_APP="app-azdevops-mock", ACR_NAME="acrmock")
            result = subprocess.run(["bash", str(ROOT/"scripts/release.sh"), IMAGE, RELEASE],
                                    env=env, text=True, capture_output=True, timeout=30)
            return result, (d/"state").read_text().strip()
    def test_successful_deploy(self):
        result, state = self.run_release(False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(state, RELEASE)
    def test_failed_smoke_rolls_back(self):
        result, state = self.run_release(True)
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertEqual(state, "bootstrap")
        self.assertIn("Previous release restored", result.stderr)

if __name__ == "__main__":
    unittest.main()
