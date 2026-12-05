import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/test-simulator.sh"
QA = "17BB6E55-DB12-4182-BD8C-BD1E43A3AE08"
SOAK = "81825882-00A2-4735-AD69-4844784DF11D"
CURRENT = "6A1F872A-5A59-445C-9504-BFB071DB9113"
OLDER = "451452D5-2082-4AB5-B46D-8704EAAC81E4"


def phone(identifier, state="Shutdown", name="Renamed phone", model="16-Pro"):
    return {"udid": identifier, "state": state, "name": name, "isAvailable": True,
            "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPhone-" + model}


def inventory(groups):
    return {
        "runtimes": [{"identifier": key, "version": version, "isAvailable": True}
                     for key, version, _ in groups],
        "devices": {key: devices for key, _, devices in groups},
    }


def run_script(data, arguments=(), minimum="17.0", script=SCRIPT):
    with tempfile.TemporaryDirectory(prefix="cike simulator selection ") as directory:
        root = Path(directory)
        (root / "scripts").mkdir()
        (root / "bin").mkdir()
        shutil.copyfile(script, root / "scripts/test-simulator.sh")
        (root / "project.yml").write_text('settings:\n  base:\n    IPHONEOS_DEPLOYMENT_TARGET: "' + minimum + '"\n')
        (root / "inventory.json").write_text(json.dumps(data))
        log = root / "calls.jsonl"
        fake = root / "bin/xcrun"
        fake.write_text("#!" + sys.executable + "\n" + '''import json, os, sys
from pathlib import Path
root = Path(os.environ["CIKE_SELECTION_FIXTURE"])
with (root / "calls.jsonl").open("a") as log:
    log.write(json.dumps(sys.argv[1:]) + "\\n")
if sys.argv[1:3] == ["simctl", "list"]:
    print((root / "inventory.json").read_text())
    sys.exit(0)
sys.exit(93)
''')
        fake.chmod(0o755)
        result = subprocess.run(
            ["/bin/bash", str(root / "scripts/test-simulator.sh"), *arguments],
            cwd=root, text=True, capture_output=True, timeout=15,
            env={**os.environ, "PATH": str(root / "bin") + os.pathsep + os.environ["PATH"],
                 "CIKE_SELECTION_FIXTURE": str(root)},
        )
        calls = [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []
        mutations = [call for call in calls if call[:2] != ["simctl", "list"]]
        return result, mutations


class SimulatorSelectionTests(unittest.TestCase):
    def test_booted_older_runtime_cannot_displace_a_compatible_phone(self):
        data = inventory([
            ("com.apple.CoreSimulator.SimRuntime.iOS-16-4", "16.4", [phone(OLDER, "Booted", model="14")]),
            ("com.apple.CoreSimulator.SimRuntime.iOS-17-0", "17.0", [phone(CURRENT, model="15-Pro")]),
        ])
        result, mutations = run_script(data)
        self.assertEqual(result.returncode, 93, result.stderr)
        self.assertEqual(mutations, [["simctl", "bootstatus", CURRENT, "-b"]])

    def test_boot_wait_handles_shutdown_starting_and_booted_devices(self):
        for state in ("Shutdown", "Booting", "Booted"):
            for arguments in ((), (CURRENT,)):
                with self.subTest(state=state, explicit=bool(arguments)):
                    data = inventory([
                        ("com.apple.CoreSimulator.SimRuntime.iOS-27-2", "27.2", [phone(CURRENT, state)]),
                    ])
                    result, mutations = run_script(data, arguments)
                    self.assertEqual(result.returncode, 93, result.stderr)
                    self.assertEqual(mutations, [["simctl", "bootstatus", CURRENT, "-b"]])

    def test_preferred_qa_on_an_old_runtime_cannot_displace_a_compatible_phone(self):
        data = inventory([
            ("com.apple.CoreSimulator.SimRuntime.iOS-18-0", "18.0", [phone(QA)]),
            ("com.apple.CoreSimulator.SimRuntime.iOS-27-2", "27.2", [phone(CURRENT, "Booted")]),
        ])
        result, mutations = run_script(data, minimum="19.0")
        self.assertEqual(result.returncode, 93, result.stderr)
        self.assertEqual(mutations, [["simctl", "bootstatus", CURRENT, "-b"]])

    def test_explicit_older_runtime_is_rejected_before_booting(self):
        data = inventory([("com.apple.CoreSimulator.SimRuntime.iOS-16-4", "16.4", [phone(OLDER, model="14")])])
        result, mutations = run_script(data, [OLDER])
        self.assertEqual(result.returncode, 2)
        self.assertEqual(mutations, [])
        self.assertIn("iOS 17.0 or newer", result.stderr)

    def test_minimum_version_comes_from_project_configuration(self):
        data = inventory([("com.apple.CoreSimulator.SimRuntime.iOS-17-0", "17.0", [phone(CURRENT, model="15-Pro")])])
        result, mutations = run_script(data, minimum="18.0")
        self.assertEqual(result.returncode, 2)
        self.assertEqual(mutations, [])
        self.assertIn("iOS 18.0 or newer", result.stderr)

    def test_compatible_explicit_lowercase_target_still_uses_native_id(self):
        data = inventory([("com.apple.CoreSimulator.SimRuntime.iOS-17-0", "17.0", [phone(CURRENT, "Booted", model="15-Pro")])])
        result, mutations = run_script(data, [CURRENT.lower()])
        self.assertEqual(result.returncode, 93, result.stderr)
        self.assertEqual(mutations, [["simctl", "bootstatus", CURRENT, "-b"]])

    def test_unavailable_wrong_hardware_and_protected_devices_are_rejected(self):
        invalid = [
            {**phone(CURRENT), "isAvailable": False},
            {**phone(CURRENT), "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPad-Pro"},
            phone(SOAK),
        ]
        for device in invalid:
            with self.subTest(device=device):
                data = inventory([("com.apple.CoreSimulator.SimRuntime.iOS-27-2", "27.2", [device])])
                result, mutations = run_script(data, [device["udid"]])
                self.assertEqual(result.returncode, 2)
                self.assertEqual(mutations, [])


if __name__ == "__main__":
    unittest.main()
