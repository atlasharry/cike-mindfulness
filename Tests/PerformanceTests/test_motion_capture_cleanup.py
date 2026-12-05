"""Exercise recorder cleanup using only an owned, isolated fake process group."""

import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import textwrap
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/capture-simulator-motion.py"


class MotionCaptureCleanupTests(unittest.TestCase):
    def test_stuck_recorder_is_reaped_and_original_timeout_is_reported(self):
        with tempfile.TemporaryDirectory(prefix="cike capture cleanup ") as directory:
            root = Path(directory)
            log = root / "test.log"
            log.write_text("scene-ready\n")
            pid_file = root / "recorder.pid"
            output = root / "capture.mov"
            recorder = root / "xcrun"
            recorder.write_text("#!" + sys.executable + "\n" + textwrap.dedent("""\
                import os
                from pathlib import Path
                import signal
                import sys
                import time

                signal.signal(signal.SIGINT, signal.SIG_IGN)
                signal.signal(signal.SIGTERM, signal.SIG_IGN)
                Path(os.environ["CIKE_RECORDER_PID"]).write_text(str(os.getpid()))
                Path(sys.argv[-1]).write_bytes(b"unfinished fixture recording")
                os.write(2, b"Recording started\\n")
                while True:
                    time.sleep(0.1)
                """))
            recorder.chmod(0o755)
            process = subprocess.Popen(
                [sys.executable, str(SCRIPT), "--log", str(log), "--marker", "scene-ready",
                 "--device", "ISOLATED_FIXTURE_ONLY", "--output", str(output),
                 "--duration", "0.05"],
                env={**os.environ, "PATH": str(root) + os.pathsep + os.environ["PATH"],
                     "CIKE_RECORDER_PID": str(pid_file), "PYTHONDONTWRITEBYTECODE": "1"},
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
            try:
                try:
                    stdout, stderr = process.communicate(timeout=30)
                except subprocess.TimeoutExpired:
                    self.fail("Recorder cleanup did not finish within 30 seconds")

                self.assertTrue(pid_file.exists(), stderr)
                recorder_pid = int(pid_file.read_text())
                try:
                    os.kill(recorder_pid, 0)
                except ProcessLookupError:
                    recorder_exists = False
                else:
                    recorder_exists = True
                self.assertFalse(recorder_exists, "Wrapper exited without reaping its stuck recorder")
                self.assertNotEqual(process.returncode, 0)
                self.assertNotIn("Recorded actual simulator:", stdout)
                self.assertIn("timed out after 15 seconds", stderr.rstrip().splitlines()[-1])
                self.assertNotIn("timed out after 10 seconds", stderr)
            finally:
                # Only this wrapper and its fake recorder belong to this group.
                try:
                    os.killpg(process.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
                process.communicate(timeout=3)


if __name__ == "__main__":
    unittest.main()
