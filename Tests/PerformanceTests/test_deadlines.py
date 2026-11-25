import contextlib
from datetime import datetime, timedelta, timezone
import importlib.util
import io
from pathlib import Path
import unittest


spec = importlib.util.spec_from_file_location(
    "performance_probe_deadline_checks",
    Path(__file__).resolve().parents[2] / "scripts" / "performance-probe.py",
)
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


class PerformanceDeadlineTests(unittest.TestCase):
    def test_current_and_future_runs_use_their_supplied_deadline(self):
        for year in [2026, 2036]:
            now = datetime(year, 11, 25, 4, 30, tzinfo=timezone.utc)
            for mode, duration, budget in [("profile", 300, 570), ("longstay", 3600, 3840)]:
                with self.subTest(year=year, mode=mode):
                    deadline = now + timedelta(hours=2)
                    self.assertEqual(probe.validate_request(True, mode, duration, deadline, now), budget)

    def test_expired_and_insufficient_windows_are_rejected_in_any_timezone(self):
        now = datetime(2026, 11, 25, 4, 30, tzinfo=timezone.utc)
        for mode, duration, budget in [("profile", 300, 570), ("longstay", 3600, 3840)]:
            for seconds in [-1, 0, budget - 1, budget]:
                with self.subTest(mode=mode, seconds=seconds):
                    deadline = (now + timedelta(seconds=seconds)).astimezone(timezone(timedelta(hours=8)))
                    with self.assertRaisesRegex(ValueError, "Insufficient window"):
                        probe.validate_request(True, mode, duration, deadline, now)
            deadline = now + timedelta(seconds=budget + 1)
            self.assertEqual(probe.validate_request(True, mode, duration, deadline, now), budget)

    def test_naive_deadlines_missing_opt_in_and_mismatched_durations_are_rejected(self):
        now = datetime(2026, 11, 25, 4, 30, tzinfo=timezone.utc)
        deadline = now + timedelta(hours=2)
        with self.assertRaisesRegex(ValueError, "timezone"):
            probe.validate_request(True, "profile", 300, deadline.replace(tzinfo=None), now)
        with self.assertRaisesRegex(ValueError, "opt-in"):
            probe.validate_request(False, "profile", 300, deadline, now)
        with self.assertRaisesRegex(ValueError, "duration"):
            probe.validate_request(True, "profile", 3600, deadline, now)

    def test_cli_requires_an_explicit_latest_end(self):
        arguments = ["--opt-in", "--mode", "profile", "--duration", "300", "--device", "qa",
                     "--xctestrun", "run.xctestrun", "--source-manifest", "sources.json",
                     "--output", "results", "--plan-only"]
        error = io.StringIO()
        with contextlib.redirect_stderr(error), self.assertRaises(SystemExit) as failure:
            probe.parser().parse_args(arguments)
        self.assertEqual(failure.exception.code, 2)
        self.assertIn("--latest-end", error.getvalue())
        arguments += ["--latest-end", "2026-11-25T14:30:00+08:00"]
        self.assertEqual(probe.parser().parse_args(arguments).latest_end, arguments[-1])


if __name__ == "__main__":
    unittest.main()
