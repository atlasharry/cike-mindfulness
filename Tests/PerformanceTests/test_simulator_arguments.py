import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/test-simulator.sh"
DEVICE = "6A1F872A-5A59-445C-9504-BFB071DB9113"
SOAK = "81825882-00A2-4735-AD69-4844784DF11D"


def run_script(arguments):
    with tempfile.TemporaryDirectory(prefix="cike simulator arguments ") as directory:
        root = Path(directory)
        (root / "scripts").mkdir()
        (root / "bin").mkdir()
        (root / "NowMindful.xcodeproj").mkdir()
        shutil.copy2(SCRIPT, root / "scripts/test-simulator.sh")
        (root / "project.yml").write_text('settings:\n  base:\n    IPHONEOS_DEPLOYMENT_TARGET: "17.0"\n')
        (root / "Package.swift").write_text("// fixture\n")
        (root / "NowMindful.xcodeproj/project.pbxproj").write_text("// fixture\n")
        fake = root / "bin/fake"
        fake.write_text("#!" + sys.executable + "\n" + '''import json, os, sys
from pathlib import Path
root = Path(os.environ["CIKE_ARGUMENT_FIXTURE"])
name = Path(sys.argv[0]).name
args = sys.argv[1:]
with (root / "calls.jsonl").open("a") as log:
    log.write(json.dumps([name, *args]) + "\\n")
if name == "git":
    print("fixture-head")
elif name == "xcrun" and args[:2] == ["simctl", "list"]:
    runtime = "com.apple.CoreSimulator.SimRuntime.iOS-27-2"
    device = {"udid": "6A1F872A-5A59-445C-9504-BFB071DB9113", "name": "QA",
              "state": "Booted", "isAvailable": True,
              "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro"}
    print(json.dumps({"runtimes": [{"identifier": runtime, "version": "27.2", "isAvailable": True}],
                      "devices": {runtime: [device]}}))
''')
        fake.chmod(0o755)
        for name in ["xcrun", "xcodebuild", "git"]:
            (root / "bin" / name).symlink_to(fake)
        result = subprocess.run(
            ["/bin/bash", str(root / "scripts/test-simulator.sh"), *arguments],
            cwd=root, text=True, capture_output=True, timeout=15,
            env={**os.environ, "PATH": str(root / "bin") + os.pathsep + os.environ["PATH"],
                 "CIKE_ARGUMENT_FIXTURE": str(root)},
        )
        log = root / "calls.jsonl"
        calls = [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []
        return result, calls, (root / "artifacts").exists()


class SimulatorArgumentTests(unittest.TestCase):
    def test_forwarded_destinations_are_rejected_before_external_commands(self):
        destination = "platform=iOS Simulator,id=" + SOAK
        for arguments in [
            [DEVICE, "-destination", destination],
            ["-destination", destination],
            [DEVICE, "-destination=" + destination],
            ["-destination"],
        ]:
            with self.subTest(arguments=arguments):
                result, calls, artifacts = run_script(arguments)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn("-destination", result.stderr)
                self.assertIn("SIMULATOR_UDID", result.stderr)
                self.assertEqual(calls, [])
                self.assertFalse(artifacts)

    def test_test_filters_and_destination_timeout_are_forwarded_unchanged(self):
        options = [
            "-only-testing:NowMindfulUITests/NowMindfulUITests/testExample",
            "-skip-testing:NowMindfulUITests/NowMindfulUITests/testOther",
            "-destination-timeout", "15",
        ]
        for target in [[], [DEVICE]]:
            with self.subTest(target=target):
                result, calls, artifacts = run_script([*target, *options])
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertTrue(artifacts)
                self.assertIn(["xcrun", "simctl", "bootstatus", DEVICE, "-b"], calls)
                command = next(call for call in calls if call[0] == "xcodebuild")
                self.assertEqual(command[-len(options):], options)
                destinations = [command[i + 1] for i, value in enumerate(command) if value == "-destination"]
                self.assertEqual(destinations, ["platform=iOS Simulator,id=" + DEVICE])

    def test_help_remains_read_only(self):
        result, calls, artifacts = run_script(["--help"])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Usage:", result.stdout)
        self.assertEqual(calls, [])
        self.assertFalse(artifacts)


if __name__ == "__main__":
    unittest.main()
