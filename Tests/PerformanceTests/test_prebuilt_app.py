import contextlib
from datetime import datetime, timedelta, timezone
import importlib.util
import io
import json
from pathlib import Path
import plistlib
import tempfile
import unittest
from unittest.mock import patch


spec = importlib.util.spec_from_file_location(
    "performance_probe_prebuilt_checks",
    Path(__file__).resolve().parents[2] / "scripts" / "performance-probe.py",
)
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


class PrebuiltApplicationTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="cike prebuilt app ")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name).resolve()
        self.bundle = self.root / "NowMindful.app"
        self.bundle.mkdir()
        self.info = {"CFBundleIdentifier": probe.BUNDLE, "CFBundleExecutable": "NowMindful"}
        self.write_info(self.info)
        (self.bundle / "NowMindful").write_bytes(b"prebuilt fixture")
        self.target = {"BlueprintName": probe.TARGET, "IsUITestBundle": True,
                       "UITargetAppPath": str(self.bundle)}

    def write_info(self, info):
        (self.bundle / "Info.plist").write_bytes(plistlib.dumps(info))

    def arguments(self, plan_only, version=1):
        run = self.root / "Manual.xctestrun"
        document = ({probe.TARGET: self.target} if version == 1 else
                    {"TestConfigurations": [{"TestTargets": [self.target]}]})
        run.write_bytes(plistlib.dumps(document))
        deadline = datetime.now(timezone.utc) + timedelta(hours=1)
        arguments = [
            "--opt-in", "--mode", "profile", "--duration", "300", "--device", "fixture",
            "--xctestrun", str(run), "--source-manifest", str(self.root / "sources.json"),
            "--output", str(self.root / "results"), "--latest-end", deadline.isoformat(),
        ]
        return arguments + (["--plan-only"] if plan_only else [])

    def assert_rejected_before_device_access(self):
        for plan_only in (False, True):
            with self.subTest(plan_only=plan_only), \
                 patch.object(probe, "source_hashes", return_value={}), \
                 patch.object(probe, "check_device", side_effect=AssertionError("Unexpected device access")) as device, \
                 patch.object(probe.subprocess, "Popen") as launch, \
                 contextlib.redirect_stdout(io.StringIO()):
                with self.assertRaises(ValueError):
                    probe.main(self.arguments(plan_only=plan_only))
                device.assert_not_called()
                launch.assert_not_called()
                self.assertFalse((self.root / "results").exists())

    def test_missing_empty_or_nonexistent_app_paths_are_rejected(self):
        for path in [None, "", " ", 123, str(self.root / "Missing.app"), str(self.bundle / "Info.plist")]:
            with self.subTest(path=path):
                if path is None:
                    self.target.pop("UITargetAppPath", None)
                else:
                    self.target["UITargetAppPath"] = path
                self.assert_rejected_before_device_access()

    def test_wrong_bundle_metadata_is_rejected(self):
        for info in [
            {**self.info, "CFBundleIdentifier": "com.example.other"},
            {**self.info, "CFBundleExecutable": "Other"},
            {"CFBundleIdentifier": probe.BUNDLE},
            [],
        ]:
            with self.subTest(info=info):
                self.write_info(info)
                self.assert_rejected_before_device_access()

    def test_missing_or_directory_executable_is_rejected(self):
        (self.bundle / "NowMindful").unlink()
        self.assert_rejected_before_device_access()
        (self.bundle / "NowMindful").mkdir()
        self.assert_rejected_before_device_access()

    def test_missing_or_unreadable_info_is_rejected(self):
        (self.bundle / "Info.plist").unlink()
        self.assert_rejected_before_device_access()
        for content in [b"invalid plist", b'<?xml version="1.0"?><plist><dict>']:
            with self.subTest(content=content):
                (self.bundle / "Info.plist").write_bytes(content)
                self.assert_rejected_before_device_access()

    def test_valid_bundle_plan_keeps_local_inputs_read_only(self):
        for version, app_path in [(1, str(self.bundle)), (1, "__TESTROOT__/NowMindful.app"),
                                  (2, "__TESTROOT__/NowMindful.app")]:
            with self.subTest(version=version, app_path=app_path):
                self.target["UITargetAppPath"] = app_path
                arguments = self.arguments(plan_only=True, version=version)
                inputs_before = {p: p.read_bytes() for p in self.root.rglob("*") if p.is_file()}
                output = io.StringIO()
                with patch.object(probe, "source_hashes", return_value={}), \
                     patch.object(probe, "check_device") as device, \
                     patch.object(probe.subprocess, "Popen") as launch, \
                     contextlib.redirect_stdout(output):
                    self.assertEqual(probe.main(arguments), 0)
                self.assertEqual(json.loads(output.getvalue())["app_bundle"], str(self.bundle))
                device.assert_not_called()
                launch.assert_not_called()
                self.assertFalse((self.root / "results").exists())
                self.assertEqual(inputs_before, {p: p.read_bytes() for p in self.root.rglob("*") if p.is_file()})


if __name__ == "__main__":
    unittest.main()
