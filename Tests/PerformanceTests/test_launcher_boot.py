import json
import os
import plistlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/run-simulator.sh"
DEVICE = "6A1F872A-5A59-445C-9504-BFB071DB9113"
CREATED = "6E95E9A2-9320-4578-8F99-F0EA77640653"
SOAK = "81825882-00A2-4735-AD69-4844784DF11D"
MODEL = "com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro"
NAME = "此刻正念 · iPhone 16 Pro"


def phone(identifier=DEVICE, state="Shutdown", model=MODEL):
    return {"udid": identifier, "name": NAME, "state": state,
            "isAvailable": True, "deviceTypeIdentifier": model}


def inventory(groups):
    data = {"runtimes": [], "devices": {}}
    for version, devices in groups:
        identifier = "com.apple.CoreSimulator.SimRuntime.iOS-" + version.replace(".", "-")
        data["runtimes"].append({"identifier": identifier, "version": version,
                                 "isAvailable": True,
                                 "supportedDeviceTypes": [{"identifier": MODEL}]})
        data["devices"][identifier] = devices
    return data


def run_launcher(listed_state="Shutdown", actual_state=None, bootstatus_exit=0, automatic=False,
                 script=SCRIPT, data=None, minimum="17.0", arguments=None,
                 simulator_apps=("Simulator.app",), packaged=False, platform="iPhoneSimulator",
                 bundle_id="com.local.cikemindfulness"):
    with tempfile.TemporaryDirectory(prefix="cike launcher boot ") as directory:
        root = Path(directory)
        (root / "scripts").mkdir()
        (root / "bin").mkdir()
        developer = root / "Xcode Test.app/Contents/Developer"
        developer.mkdir(parents=True)
        for app in simulator_apps:
            (developer.parent / "Applications" / app).mkdir(parents=True, exist_ok=True)
        executable = root / ("在模拟器中打开.command" if packaged else "scripts/run-simulator.sh")
        shutil.copy2(script, executable)
        if packaged:
            product = root / "NowMindful.app"
            product.mkdir()
            (product / "NowMindful").touch(mode=0o755)
            info = {"CFBundleIdentifier": bundle_id, "CFBundleSupportedPlatforms": [platform], "MinimumOSVersion": "17.0"}
            (product / "Info.plist").write_bytes(plistlib.dumps(info))
        (root / "project.yml").write_text(
            'settings:\n  base:\n    IPHONEOS_DEPLOYMENT_TARGET: "' + minimum + '"\n'
            if minimum is not None else "settings: {}\n")
        (root / "inventory.json").write_text(json.dumps(
            data if data is not None else inventory([("27.2", [phone(state=listed_state)])])))
        config = {
            "actual_state": actual_state or listed_state,
            "bootstatus_exit": bootstatus_exit,
            "developer": str(developer),
            "created_device": CREATED,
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
        print((root / "inventory.json").read_text())
    elif args[:2] == ["simctl", "create"]:
        data = json.loads((root / "inventory.json").read_text())
        data["devices"].setdefault(args[4], []).append({
            "udid": config["created_device"], "name": args[2], "deviceTypeIdentifier": args[3],
            "state": "Shutdown", "isAvailable": True})
        (root / "inventory.json").write_text(json.dumps(data))
        print(config["created_device"])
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
        if arguments is None:
            arguments = [] if automatic else [DEVICE]
        result = subprocess.run(
            ["/bin/bash", str(executable), *arguments],
            cwd=root, text=True, capture_output=True, timeout=15,
            env={**os.environ, "PATH": str(root / "bin") + os.pathsep + os.environ["PATH"],
                 "CIKE_BOOT_FIXTURE": str(root)},
        )
        log = root / "calls.jsonl"
        calls = [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []
        return result, calls


class LauncherBootTests(unittest.TestCase):
    def assert_launched(self, result, calls, device=DEVICE):
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(["xcrun", "simctl", "bootstatus", device, "-b"], calls)
        self.assertIn(["build-simulator.sh"], calls)
        self.assertIn(["xcrun", "simctl", "launch", device, "com.local.cikemindfulness"], calls)

    def assert_no_mutations(self, calls):
        self.assertFalse(any(call[0] in ("build-simulator.sh", "open")
                             or call[0] == "xcrun" and call[1:3] != ["simctl", "list"]
                             for call in calls), calls)

    def test_prebuilt_archive_uses_its_own_simulator_and_skips_build(self):
        result, calls = run_launcher(packaged=True, automatic=True, minimum=None)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn(["build-simulator.sh"], calls)
        create = next(call for call in calls if call[:3] == ["xcrun", "simctl", "create"])
        self.assertEqual(create[3], "此刻正念 · 2.0 体验")
        install = next(call for call in calls if call[:3] == ["xcrun", "simctl", "install"])
        self.assertEqual(install[3], CREATED)
        self.assertEqual(Path(install[4]).name, "NowMindful.app")
        self.assertIn(["xcrun", "simctl", "launch", "--terminate-running-process",
                       CREATED, "com.local.cikemindfulness"], calls)

    def test_prebuilt_rejects_device_or_unrelated_bundles_before_boot(self):
        for option in [{"platform": "iPhoneOS"}, {"bundle_id": "example.unrelated"}]:
            with self.subTest(option=option):
                result, calls = run_launcher(packaged=True, **option)
                self.assertNotEqual(result.returncode, 0)
                self.assert_no_mutations(calls)

    def test_prebuilt_minimum_comes_from_bundle_and_protected_device_is_excluded(self):
        result, calls = run_launcher(packaged=True, minimum="16.0", data=inventory([("16.6", [phone()])]))
        self.assertNotEqual(result.returncode, 0)
        self.assert_no_mutations(calls)
        result, calls = run_launcher(packaged=True, arguments=[SOAK])
        self.assertNotEqual(result.returncode, 0)
        self.assert_no_mutations(calls)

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

    def test_explicit_old_runtime_is_rejected_before_boot_or_build(self):
        data = inventory([("16.4", [phone(model="com.apple.CoreSimulator.SimDeviceType.iPhone-14")])])
        result, calls = run_launcher(data=data)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("iOS 17.0 or newer", result.stderr)
        self.assert_no_mutations(calls)

    def test_minimum_version_comes_from_project_configuration(self):
        data = inventory([("18.0", [phone()])])
        for automatic in (False, True):
            with self.subTest(automatic=automatic):
                result, calls = run_launcher(data=data, minimum="19.0", automatic=automatic)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn("iOS 19.0 or newer", result.stderr)
                self.assert_no_mutations(calls)

    def test_missing_deployment_target_is_rejected_before_mutations(self):
        result, calls = run_launcher(minimum=None, automatic=True)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("deployment target from project.yml", result.stderr)
        self.assert_no_mutations(calls)

    def test_explicit_exact_minimum_and_newer_versions_launch(self):
        for version, minimum in (("17.0", "17.0.0"), ("17.10", "17.9"), ("18.0", "17.0")):
            with self.subTest(version=version, minimum=minimum):
                data = inventory([(version, [phone()])])
                self.assert_launched(*run_launcher(data=data, minimum=minimum,
                                                   arguments=[DEVICE.lower()]))

    def test_automatic_selection_reuses_newest_compatible_named_phone(self):
        data = inventory([("17.9", [phone(CREATED)]), ("17.10", [phone()])])
        data["runtimes"].append({"identifier": "com.apple.CoreSimulator.SimRuntime.iOS-18-0",
                                 "version": "18.0", "isAvailable": True,
                                 "supportedDeviceTypes": []})
        result, calls = run_launcher(data=data, automatic=True)
        self.assert_launched(result, calls)
        self.assertFalse(any(call[:3] == ["xcrun", "simctl", "create"] for call in calls))

    def test_automatic_selection_creates_on_newest_compatible_runtime(self):
        data = inventory([("16.4", []), ("17.0", []), ("17.10", [])])
        result, calls = run_launcher(data=data, automatic=True)
        self.assert_launched(result, calls, device=CREATED)
        self.assertIn(["xcrun", "simctl", "create", NAME, MODEL,
                       "com.apple.CoreSimulator.SimRuntime.iOS-17-10"], calls)

    def test_automatic_selection_cannot_create_on_an_old_runtime(self):
        result, calls = run_launcher(data=inventory([("18.0", [])]), minimum="19.0", automatic=True)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("iOS 19.0 or newer", result.stderr)
        self.assert_no_mutations(calls)

    def test_automatically_selected_protected_phone_stays_rejected(self):
        result, calls = run_launcher(data=inventory([("27.2", [phone(SOAK)])]), automatic=True)
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertIn("dedicated eight-hour soak simulator", result.stderr)
        self.assert_no_mutations(calls)

    def test_unavailable_runtime_wrong_hardware_and_protected_phone_stay_rejected(self):
        fixtures = [
            inventory([("27.2", [{**phone(), "isAvailable": False}])]),
            inventory([("27.2", [phone(model="com.apple.CoreSimulator.SimDeviceType.iPad-Pro")])]),
            inventory([("27.2", [phone(SOAK)])]),
        ]
        unavailable_runtime = inventory([("27.2", [phone()])])
        unavailable_runtime["runtimes"][0]["isAvailable"] = False
        fixtures.append(unavailable_runtime)
        for data in fixtures:
            device = next(iter(data["devices"].values()))[0]["udid"]
            with self.subTest(device=device, data=data):
                result, calls = run_launcher(data=data, arguments=[device.lower()])
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assert_no_mutations(calls)

    def test_help_and_invalid_arguments_remain_read_only(self):
        for arguments, code in ((["--help"], 0), (["-h"], 0), (["--unknown"], 2), ([DEVICE, DEVICE], 2)):
            with self.subTest(arguments=arguments):
                result, calls = run_launcher(arguments=arguments)
                self.assertEqual(result.returncode, code, result.stderr)
                self.assertIn("Usage:", result.stdout + result.stderr)
                self.assertEqual(calls, [])

    def test_simulator_app_preference_and_devicehub_fallback_are_preserved(self):
        for apps, expected in ((["Simulator.app", "DeviceHub.app"], "Simulator.app"),
                               (["DeviceHub.app"], "DeviceHub.app")):
            with self.subTest(apps=apps):
                result, calls = run_launcher(simulator_apps=apps)
                self.assert_launched(result, calls)
                opened = [call[1] for call in calls if call[0] == "open"]
                self.assertEqual(len(opened), 1)
                self.assertTrue(opened[0].endswith("/Applications/" + expected), opened)


if __name__ == "__main__":
    unittest.main()
