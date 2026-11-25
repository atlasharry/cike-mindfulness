import importlib.util
import json
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "performance_probe_device_checks",
    Path(__file__).resolve().parents[2] / "scripts" / "performance-probe.py",
)
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


class PerformanceDeviceTests(unittest.TestCase):
    device_id = "EABC6308-562D-4883-A48A-868AC9C5BE70"

    def setUp(self):
        self.device = {
            "udid": self.device_id,
            "name": "Current performance check",
            "state": "Booted",
            "isAvailable": True,
            "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro",
        }

    def check(self, setting, devices=None, device_id=None, content_size="large"):
        listing = json.dumps({"devices": {"runtime": [self.device] if devices is None else devices}})
        with patch.object(probe, "command", side_effect=[listing, content_size, "light"]), \
             patch.object(probe.subprocess, "run", return_value=setting):
            return probe.check_device(device_id or self.device_id)

    def test_new_and_lowercase_iphone_identifiers_are_accepted(self):
        result = self.check(subprocess.CompletedProcess([], 0, "0\n", ""),
                            device_id=self.device_id.lower())
        self.assertEqual(result["device"], self.device_id.lower())
        self.assertFalse(result["reduce_motion_defaulted"])

    def test_missing_preference_on_fresh_device_uses_default_off(self):
        errors = [
            "Error: Could not find key 'ReduceMotionEnabled' in domain 'com.apple.Accessibility'.",
            "Error: Domain 'com.apple.Accessibility' not found.",
        ]
        for error in errors:
            with self.subTest(error=error):
                result = self.check(subprocess.CompletedProcess([], 1, "", error + "\n"))
                self.assertEqual(result["reduce_motion"], "0")
                self.assertTrue(result["reduce_motion_defaulted"])

    def test_other_preference_failures_propagate(self):
        for code, error in [(1, "Permission denied"), (2, "Error: Domain 'com.apple.Accessibility' not found.")]:
            with self.subTest(code=code, error=error), self.assertRaises(RuntimeError):
                self.check(subprocess.CompletedProcess([], code, "", error))

    def test_devices_are_checked_before_reading_preferences(self):
        variants = [
            [],
            [{**self.device, "state": "Shutdown"}],
            [{**self.device, "isAvailable": False}],
            [{**self.device, "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPad-Pro"}],
        ]
        for devices in variants:
            with self.subTest(devices=devices), \
                 patch.object(probe, "command", return_value=json.dumps({"devices": {"runtime": devices}})), \
                 patch.object(probe.subprocess, "run") as preferences:
                with self.assertRaises(ValueError):
                    probe.check_device(self.device_id)
                preferences.assert_not_called()

    def test_enabled_reduce_motion_and_accessibility_type_are_rejected(self):
        with self.assertRaises(ValueError):
            self.check(subprocess.CompletedProcess([], 0, "1\n", ""))
        with self.assertRaises(ValueError):
            self.check(subprocess.CompletedProcess([], 0, "0\n", ""),
                       content_size="accessibility-extra-extra-extra-large")


if __name__ == "__main__":
    unittest.main()
