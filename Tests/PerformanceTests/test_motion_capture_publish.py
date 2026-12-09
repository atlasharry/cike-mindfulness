"""Keep an existing preview intact until an isolated fake recorder finalizes."""

import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import textwrap
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/capture-simulator-motion.py"
OLD_VIDEO = b"previous good preview"
NEW_VIDEO = b"fresh finalized fixture recording"


class MotionCapturePublishTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="cike capture publish ")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.log = self.root / "test.log"
        self.log.write_text("scene-ready\n")
        self.output = self.root / "preview files" / "actual motion preview.mov"
        self.output.parent.mkdir()
        self.output.write_bytes(OLD_VIDEO)
        self.trace = self.root / "recorder.json"
        recorder = self.root / "xcrun"
        recorder.write_text("#!" + sys.executable + "\n" + textwrap.dedent("""\
            import json
            import os
            from pathlib import Path
            import signal
            import sys
            import time

            output = Path(sys.argv[-1])
            requested = Path(os.environ["CIKE_REQUESTED_OUTPUT"])
            mode = os.environ["CIKE_CAPTURE_MODE"]
            if mode != "missing":
                output.write_bytes(b"" if mode == "empty" else b"unfinished recording")
            Path(os.environ["CIKE_RECORDER_TRACE"]).write_text(json.dumps({
                "output": str(output),
                "previous_during_recording": requested.read_text(),
            }))

            def finish(signum, frame):
                if mode == "success":
                    output.write_bytes(b"fresh finalized fixture recording")
                raise SystemExit(42 if mode == "failed" else 0)

            signal.signal(signal.SIGINT, finish)
            if mode == "startup-failed":
                os.write(2, b"Fixture startup failed\\n")
                raise SystemExit(42)
            os.write(2, b"Recording started\\n")
            while True:
                time.sleep(0.1)
            """))
        recorder.chmod(0o755)

    def capture(self, mode):
        process = subprocess.Popen(
            [sys.executable, str(SCRIPT), "--log", str(self.log), "--marker", "scene-ready",
             "--device", "ISOLATED_FIXTURE_ONLY", "--output", str(self.output),
             "--duration", "0.05"],
            env={**os.environ, "PATH": str(self.root) + os.pathsep + os.environ["PATH"],
                 "CIKE_REQUESTED_OUTPUT": str(self.output), "CIKE_CAPTURE_MODE": mode,
                 "CIKE_RECORDER_TRACE": str(self.trace), "PYTHONDONTWRITEBYTECODE": "1"},
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
        try:
            stdout, stderr = process.communicate(timeout=4)
            return process.returncode, stdout, stderr
        finally:
            # Never signal unrelated processes or a real simulator recorder.
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.communicate(timeout=3)

    def assert_only_requested_output_remains(self):
        self.assertEqual(list(self.output.parent.iterdir()), [self.output])

    def test_failed_recording_preserves_previous_preview_and_removes_partial(self):
        for mode in ("startup-failed", "failed"):
            with self.subTest(mode=mode):
                self.output.write_bytes(OLD_VIDEO)
                code, stdout, stderr = self.capture(mode)
                self.assertEqual(self.output.read_bytes(), OLD_VIDEO)
                self.assertNotEqual(code, 0, stderr)
                self.assertNotIn("Recorded actual simulator:", stdout)
                self.assert_only_requested_output_remains()

    def test_success_without_fresh_nonempty_video_is_rejected(self):
        for mode in ("missing", "empty"):
            with self.subTest(mode=mode):
                self.output.write_bytes(OLD_VIDEO)
                code, stdout, stderr = self.capture(mode)
                self.assertNotEqual(code, 0, stderr)
                self.assertIn("Recording failed", stderr)
                self.assertNotIn("Recorded actual simulator:", stdout)
                self.assertEqual(self.output.read_bytes(), OLD_VIDEO)
                self.assert_only_requested_output_remains()

    def test_success_publishes_complete_video_without_exposing_partial(self):
        staged_paths = []
        for _ in range(2):
            self.output.write_bytes(OLD_VIDEO)
            code, stdout, stderr = self.capture("success")
            self.assertEqual(code, 0, stderr)
            trace = json.loads(self.trace.read_text())
            self.assertEqual(trace["previous_during_recording"], OLD_VIDEO.decode())
            staged = Path(trace["output"])
            self.assertNotEqual(staged, self.output)
            self.assertEqual(staged.name, self.output.name)
            self.assertEqual(self.output.read_bytes(), NEW_VIDEO)
            self.assertIn(str(self.output.resolve()), stdout)
            self.assert_only_requested_output_remains()
            staged_paths.append(staged)
        self.assertNotEqual(*staged_paths)


if __name__ == "__main__":
    unittest.main()
