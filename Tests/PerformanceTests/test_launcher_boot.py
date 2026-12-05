import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/run-simulator.sh"
DEVICE = "6A1F872A-5A59-445C-9504-BFB071DB9113"


def run_launcher(listed_state, actual_state=None, bootstatus_exit=0, automatic=False, script=SCRIPT):
    with tempfile.TemporaryDirectory(prefix="cike launcher boot ") as directory:
        root = Path(directory)
        (root / "scripts").mkdir()
        (root / "bin").mkdir()
        developer = root / "Xcode Test.app/Contents/Developer"
        developer.mkdir(parents=True)
        (developer.parent / "Applications/Simulator.app").mkdir(parents=True)
        shutil.copy2(script, root / "scripts/run-simulator.sh")
        config = {
            "listed_state": listed_state,
            "actual_state": actual_state or listed_state,
            "bootstatus_exit": bootstatus_exit,
            "developer": str(developer),
        }
        (root / "config.json").write_text(json.dumps(config))
        fake = root / "bin/fake"
        fake.write_text("#!" + sys.executable + "\n" + r'''
import json
import os
from pathlib import Path
import sys

root = Path(os.environ["CIKE_BOOT_FIXTURE"])
config = json.loads((root / "config.json").read_text())
name = Path(sys.argv[0]).name
args = sys.argv[1:]
with (root / "calls.jsonl").open("a") as log:
    log.write(json.dumps([name, *args]) + "\n")
if name == "xcode-select":
    print(config["developer"])
elif name == "xcrun":
    if args[:2] == ["simctl", "list"]:
        runtime = "com.apple.CoreSimulator.SimRuntime.iOS-27-2"
        model = "com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro"
        device = {"udid": "6A1F872A-5A59-445C-9504-BFB071DB9113",
                  "name": "此刻正念 · iPhone 16 Pro", "state": config["listed_state"],
                  "isAvailable": True, "deviceTypeIdentifier": model}
        print(json.dumps({"devices": {runtime: [device]}, "runtimes": [
            {"identifier": runtime, "version": "27.2", "isAvailable": True,
             "supportedDeviceTypes": [{"identifier": model}]}]}))
    elif args[:2] == ["simctl", "boot"] and config["actual_state"] != "Shutdown":
        print("Unable to boot device in current state: " + config["actual_state"], file=sys.stderr)
        sys.exit(149)
    elif args[:2] == ["simctl", "bootstatus"]:
        if config["bootstatus_exit"]:
            print("Boot monitoring failed", file=sys.stderr)
        sys.exit(config["bootstatus_exit"])
''')
        fake.chmod(0o755)
        for name in ["xcode-select", "xcrun", "open"]:
            (root / "bin" / name).symlink_to(fake)
        (root / "scripts/build-simulator.sh").symlink_to(fake)
        result = subprocess.run(
            ["/bin/bash", str(root / "scripts/run-simulator.sh"), *([] if automatic else [DEVICE])],
            cwd=root, text=True, capture_output=True, timeout=15,
            env={**os.environ, "PATH": str(root / "bin") + os.pathsep + os.environ["PATH"],
                 "CIKE_BOOT_FIXTURE": str(root)},
        )
        calls = [json.loads(line) for line in (root / "calls.jsonl").read_text().splitlines()]
        return result, calls


class LauncherBootTests(unittest.TestCase):
    def assert_launched(self, result, calls):
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(["xcrun", "simctl", "bootstatus", DEVICE, "-b"], calls)
        self.assertIn(["build-simulator.sh"], calls)
        self.assertIn(["xcrun", "simctl", "launch", DEVICE, "com.local.cikemindfulness"], calls)

    def test_already_starting_device_finishes_launch(self):
        self.assert_launched(*run_launcher("Booting"))

    def test_device_started_after_snapshot_finishes_launch(self):
        self.assert_launched(*run_launcher("Shutdown", actual_state="Booting"))

    def test_shutdown_and_booted_devices_still_launch(self):
        for state in ["Shutdown", "Booted"]:
            with self.subTest(state=state):
                self.assert_launched(*run_launcher(state))

    def test_automatically_selected_device_uses_same_boot_wait(self):
        self.assert_launched(*run_launcher("Booting", automatic=True))

    def test_boot_monitor_failure_stops_before_build_or_install(self):
        result, calls = run_launcher("Booted", bootstatus_exit=23)
        self.assertEqual(result.returncode, 23)
        self.assertIn("Boot monitoring failed", result.stderr)
        self.assertNotIn(["build-simulator.sh"], calls)
        self.assertFalse(any(call[:3] == ["xcrun", "simctl", "install"] for call in calls))
        self.assertFalse(any(call[:3] == ["xcrun", "simctl", "launch"] for call in calls))


if __name__ == "__main__":
    unittest.main()
