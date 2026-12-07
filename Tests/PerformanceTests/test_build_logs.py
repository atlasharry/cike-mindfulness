import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/build-simulator.sh"


class BuildLogTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory(prefix="cike build logs ")
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        (self.root / "scripts").mkdir()
        (self.root / "bin").mkdir()
        shutil.copy2(SCRIPT, self.root / "scripts/build-simulator.sh")
        fake = self.root / "bin/xcodebuild"
        fake.write_text("#!" + sys.executable + "\n" + '''import os, sys, time
from pathlib import Path
root = Path(os.environ["CIKE_BUILD_FIXTURE"])
name = os.environ["CIKE_BUILD_NAME"]
print(name + " compiler stdout", flush=True)
print(name + " compiler stderr", file=sys.stderr, flush=True)
(root / (name + ".started")).touch()
waiting_for = os.environ.get("CIKE_BUILD_WAIT_FOR")
if waiting_for:
    deadline = time.monotonic() + 5
    while not (root / waiting_for).exists():
        if time.monotonic() >= deadline:
            sys.exit(99)
        time.sleep(0.01)
(root / (name + ".finished")).touch()
sys.exit(int(os.environ["CIKE_BUILD_EXIT"]))
''')
        fake.chmod(0o755)

    def start_build(self, name, exit_code=0, waiting_for=""):
        process = subprocess.Popen(
            ["/bin/bash", str(self.root / "scripts/build-simulator.sh")],
            cwd=self.root, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            env={**os.environ,
                 "PATH": str(self.root / "bin") + os.pathsep + os.environ["PATH"],
                 "CIKE_BUILD_FIXTURE": str(self.root), "CIKE_BUILD_NAME": name,
                 "CIKE_BUILD_EXIT": str(exit_code), "CIKE_BUILD_WAIT_FOR": waiting_for},
        )
        self.addCleanup(self.stop_build, process)
        return process

    @staticmethod
    def stop_build(process):
        if process.poll() is None:
            process.terminate()
        process.communicate(timeout=10)

    def reported_log(self, output):
        match = re.search(r"(?:Full log: |Build log: )([^\n]+)", output)
        self.assertIsNotNone(match, output)
        path = Path(match.group(1))
        self.assertTrue(path.is_file(), str(path))
        return path

    def test_failure_retains_its_diagnostics_after_a_retry(self):
        failed = self.start_build("failed", exit_code=42)
        _, stderr = failed.communicate(timeout=10)
        self.assertEqual(failed.returncode, 42, stderr)
        self.assertIn("failed compiler stderr", stderr)
        log = self.reported_log(stderr)
        original = log.read_text()

        retry = self.start_build("retry")
        _, retry_stderr = retry.communicate(timeout=10)
        self.assertEqual(retry.returncode, 0, retry_stderr)
        self.assertEqual(log.read_text(), original)

    def test_overlapping_builds_do_not_replace_failure_evidence(self):
        failed = self.start_build("failed", exit_code=43, waiting_for="other.finished")
        deadline = time.monotonic() + 5
        while not (self.root / "failed.started").exists() and time.monotonic() < deadline:
            time.sleep(0.01)
        self.assertTrue((self.root / "failed.started").exists())

        other = self.start_build("other")
        other_stdout, other_stderr = other.communicate(timeout=10)
        _, failed_stderr = failed.communicate(timeout=10)
        self.assertEqual(other.returncode, 0, other_stderr)
        self.assertEqual(failed.returncode, 43, failed_stderr)
        self.assertIn("failed compiler stderr", failed_stderr)
        self.assertNotIn("other compiler", failed_stderr)
        self.assertNotEqual(self.reported_log(failed_stderr), self.reported_log(other_stdout))

    def test_success_reports_a_log_with_both_output_streams(self):
        process = self.start_build("successful")
        stdout, stderr = process.communicate(timeout=10)
        self.assertEqual(process.returncode, 0, stderr)
        self.assertIn("Simulator build ready:", stdout)
        content = self.reported_log(stdout).read_text()
        self.assertIn("successful compiler stdout", content)
        self.assertIn("successful compiler stderr", content)


if __name__ == "__main__":
    unittest.main()
