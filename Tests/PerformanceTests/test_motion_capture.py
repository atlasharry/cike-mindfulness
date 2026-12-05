"""Exercise recorder startup through an isolated fake xcrun, never a simulator."""

import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import textwrap
import time
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/capture-simulator-motion.py"


class MotionCaptureTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="cike motion capture ")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.log = self.root / "test.log"
        self.log.write_text("scene-ready\n")
        self.output = self.root / "capture.mov"
        recorder = self.root / "xcrun"
        recorder.write_text(textwrap.dedent("""\
            #!/usr/bin/env python3
            import os
            from pathlib import Path
            import signal
            import sys
            import time

            def finish(signum, frame):
                Path(sys.argv[-1]).write_bytes(b"finalized fixture recording")
                raise SystemExit(0)

            signal.signal(signal.SIGINT, finish)
            mode = os.environ["MOTION_CAPTURE_FIXTURE"]
            if mode == "coalesced":
                os.write(2, b"Detected file type 'QuickTime Movie' from extension\\nRecording started\\n")
            elif mode == "split":
                os.write(2, b"Recorder startup\\nRecording sta")
                time.sleep(0.05)
                os.write(2, b"rted")
            elif mode == "partial":
                os.write(2, b"Recorder is initializing")
            elif mode == "early-exit":
                os.write(2, b"Recorder failed\\n")
                raise SystemExit(42)
            else:
                raise SystemExit("Unknown isolated fixture")
            while True:
                time.sleep(0.1)
            """))
        recorder.chmod(0o755)

    def capture(self, mode, timeout=3):
        environment = {**os.environ, "PATH": str(self.root) + os.pathsep + os.environ["PATH"],
                       "MOTION_CAPTURE_FIXTURE": mode, "PYTHONDONTWRITEBYTECODE": "1"}
        process = subprocess.Popen(
            [sys.executable, str(SCRIPT), "--log", str(self.log), "--marker", "scene-ready",
             "--device", "ISOLATED_FIXTURE_ONLY", "--output", str(self.output), "--duration", "0.05"],
            env=environment, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
            start_new_session=True)
        try:
            try:
                stdout, stderr = process.communicate(timeout=timeout)
            except subprocess.TimeoutExpired:
                self.fail(f"Capture did not finish within {timeout} seconds for {mode} stderr")
            return process.returncode, stdout, stderr
        finally:
            # This process group contains only this wrapper and its fake recorder.
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.communicate(timeout=3)

    def test_ready_after_banner_in_one_write_starts_recording(self):
        code, stdout, stderr = self.capture("coalesced")
        self.assertEqual(code, 0, stderr)
        self.assertIn("Recorded actual simulator:", stdout)
        self.assertEqual(self.output.read_bytes(), b"finalized fixture recording")

    def test_split_ready_marker_without_newline_starts_recording(self):
        code, _, stderr = self.capture("split")
        self.assertEqual(code, 0, stderr)
        self.assertEqual(self.output.read_bytes(), b"finalized fixture recording")

    def test_partial_line_cannot_block_startup_deadline(self):
        started = time.monotonic()
        code, _, stderr = self.capture("partial", timeout=23)
        self.assertNotEqual(code, 0)
        self.assertIn("Simulator did not confirm recording started", stderr)
        self.assertLess(time.monotonic() - started, 23)
        self.assertFalse(self.output.exists())

    def test_recorder_exit_before_ready_is_a_failure(self):
        code, _, stderr = self.capture("early-exit")
        self.assertNotEqual(code, 0)
        self.assertIn("Simulator did not confirm recording started", stderr)
        self.assertFalse(self.output.exists())


if __name__ == "__main__":
    unittest.main()
