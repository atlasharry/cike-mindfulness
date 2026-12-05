import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/capture-simulator-motion.py"


class MotionCaptureArgumentTests(unittest.TestCase):
    def test_invalid_durations_fail_before_recording_or_output_creation(self):
        for duration in ("0", "-1", "nan", "inf", "-inf", "invalid"):
            with self.subTest(duration=duration), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                (root / "test.log").write_text("scene-ready\n")
                fake = root / "xcrun"
                fake.write_text(
                    "#!" + sys.executable + "\n"
                    "import os, pathlib, sys, time\n"
                    "pathlib.Path(os.environ['CIKE_CALL_FILE']).write_text('called')\n"
                    "pathlib.Path(sys.argv[-1]).write_bytes(b'video fixture')\n"
                    "sys.stderr.write('Recording started\\n'); sys.stderr.flush()\n"
                    "time.sleep(30)\n"
                )
                fake.chmod(0o755)
                result = subprocess.run(
                    [sys.executable, str(SCRIPT), "--log", str(root / "test.log"),
                     "--marker", "scene-ready", "--device", "fixture",
                     "--output", str(root / "results/movie.mov"), "--duration=" + duration],
                    env={**os.environ, "PATH": str(root) + os.pathsep + os.environ["PATH"],
                         "CIKE_CALL_FILE": str(root / "called")},
                    text=True, capture_output=True, timeout=5,
                )
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn("finite positive", result.stderr)
                self.assertFalse((root / "called").exists())
                self.assertFalse((root / "results").exists())


if __name__ == "__main__":
    unittest.main()
