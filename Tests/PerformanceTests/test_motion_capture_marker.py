import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/capture-simulator-motion.py"


class MotionCaptureMarkerTests(unittest.TestCase):
    def test_blank_scene_markers_are_rejected_before_recorder_or_output_creation(self):
        for marker in ("", " ", "\t", "\n"):
            with self.subTest(marker=repr(marker)), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                log = root / "test.log"
                # No XCTest scene has arrived. An empty/whitespace substring
                # must not turn this unrelated output into a recording trigger.
                log.write_text("Waiting for XCTest...\n \t\n")
                fake = root / "xcrun"
                fake.write_text(
                    "#!" + sys.executable + "\n"
                    "import os, pathlib\n"
                    "pathlib.Path(os.environ['CIKE_MARKER_CALL']).write_text('called')\n"
                )
                fake.chmod(0o755)
                result = subprocess.run(
                    [sys.executable, str(SCRIPT), "--log", str(log), "--marker", marker,
                     "--device", "ISOLATED_FIXTURE_ONLY", "--duration", "0.05",
                     "--output", str(root / "results/capture.mov")],
                    env={**os.environ, "PATH": str(root) + os.pathsep + os.environ["PATH"],
                         "CIKE_MARKER_CALL": str(root / "called")},
                    capture_output=True, text=True, timeout=3,
                )
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn("non-blank scene marker", result.stderr)
                self.assertFalse((root / "called").exists())
                self.assertFalse((root / "results").exists())


if __name__ == "__main__":
    unittest.main()
