"""Exercise the real log-polling loop with files and a deterministic clock."""

from pathlib import Path
import os
import runpy
import sys
import tempfile
import unittest
from unittest import mock


SCRIPT = Path(__file__).resolve().parents[2] / "scripts/capture-simulator-motion.py"


class RecordingRequested(Exception):
    """Stop at the recorder boundary without launching any process."""


class CountedReader:
    def __init__(self, stream, record_read):
        self.stream = stream
        self.record_read = record_read

    def __getattr__(self, name):
        return getattr(self.stream, name)

    def __enter__(self):
        return self

    def __exit__(self, *args):
        return self.stream.__exit__(*args)

    def read(self, *args):
        data = self.stream.read(*args)
        # Text reads occur only in the old implementation. Benchmark fixtures
        # are ASCII, so this also counts its bytes exactly for before/after runs.
        self.record_read(len(data if isinstance(data, bytes) else data.encode("utf-8")))
        return data


class MotionCaptureMarkerReadTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="cike marker reads ")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.log = self.root / "test.log"

    def append(self, data):
        with self.log.open("ab") as stream:
            stream.write(data)

    def replace(self, data):
        replacement = self.root / "replacement.log"
        replacement.write_bytes(data)
        os.replace(replacement, self.log)

    def poll(self, initial, marker="scene-ready", actions=()):
        if initial is not None:
            self.log.write_bytes(initial)
        self.bytes_read = 0
        self.sleeps = 0
        streams = []
        original_open = Path.open

        def record_read(size):
            self.bytes_read += size

        def open_counted(path, *args, **kwargs):
            stream = original_open(path, *args, **kwargs)
            mode = args[0] if args else kwargs.get("mode", "r")
            if path == self.log and "r" in mode:
                streams.append(stream)
                return CountedReader(stream, record_read)
            return stream

        def sleep(seconds):
            self.assertEqual(seconds, 0.2)
            self.sleeps += 1
            if self.sleeps <= len(actions):
                actions[self.sleeps - 1]()

        def request_recording(*args, **kwargs):
            self.assertTrue(all(stream.closed for stream in streams))
            raise RecordingRequested

        arguments = [str(SCRIPT), "--log", str(self.log), "--marker", marker,
                     "--device", "ISOLATED_FIXTURE_ONLY", "--output", str(self.root / "capture.mov")]
        with mock.patch.object(sys, "argv", arguments), \
                mock.patch.object(Path, "open", open_counted), \
                mock.patch("time.monotonic", side_effect=lambda: self.sleeps * 0.2), \
                mock.patch("time.sleep", side_effect=sleep), \
                mock.patch("subprocess.Popen", side_effect=request_recording):
            try:
                runpy.run_path(str(SCRIPT), run_name="__main__")
            except RecordingRequested:
                return True
            except SystemExit as error:
                self.assertEqual(str(error), "XCTest scene marker did not arrive within 60 seconds")
                self.assertTrue(all(stream.closed for stream in streams))
                return False
        self.fail("Capture exited without a marker result")

    def test_preexisting_unicode_marker_crosses_a_read_boundary(self):
        marker = "到达🌿"
        self.assertTrue(self.poll(b"x" * (65536 - 1) + marker.encode("utf-8"), marker))
        self.assertEqual(self.sleeps, 0)

    def test_absent_log_is_read_when_created(self):
        self.assertTrue(self.poll(None, actions=[lambda: self.log.write_bytes(b"scene-ready")]))
        self.assertEqual(self.sleeps, 1)

    def test_unicode_marker_arrives_one_byte_at_a_time_without_a_newline(self):
        marker = "场景🌿-ready"
        encoded = marker.encode("utf-8")
        actions = [lambda byte=byte: self.append(bytes([byte])) for byte in encoded]
        self.assertTrue(self.poll(b"XCTest output\n", marker, actions))
        self.assertEqual(self.sleeps, len(encoded))

    def test_text_newline_translation_survives_a_split_crlf(self):
        self.assertTrue(self.poll(b"scene\r", "scene\nready", [lambda: self.append(b"\nready")]))
        self.assertEqual(self.sleeps, 1)

    def test_invalid_utf8_keeps_replacement_text_matching(self):
        self.assertTrue(self.poll(b"scene-\xffready", "scene-\ufffdready"))

    def test_incomplete_utf8_at_eof_matches_the_current_text_snapshot(self):
        self.assertTrue(self.poll(b"scene-\xe2", "scene-\ufffd"))

    def test_temporary_eof_replacement_is_not_carried_into_an_append(self):
        actions = [lambda: self.append(b"\x82\xacx"), lambda: self.append(b"\xffx")]
        self.assertTrue(self.poll(b"\xe2", "\ufffdx", actions))
        self.assertEqual(self.sleeps, 2)

    def test_replaced_log_does_not_join_marker_fragments(self):
        actions = [lambda: self.replace(b"ready"), lambda: self.append(b"\nscene-ready")]
        self.assertTrue(self.poll(b"XCTest output\nscene-", actions=actions))
        self.assertEqual(self.sleeps, 2)

    def test_truncated_log_does_not_join_marker_fragments(self):
        actions = [lambda: self.log.write_bytes(b"ready"), lambda: self.append(b"\nscene-ready")]
        self.assertTrue(self.poll(b"XCTest output\nscene-", actions=actions))
        self.assertEqual(self.sleeps, 2)

    def test_same_size_rewrite_with_changed_mtime_is_rescanned(self):
        def rewrite():
            modified = self.log.stat().st_mtime_ns + 1_000_000_000
            self.log.write_bytes(b"scene-ready")
            os.utime(self.log, ns=(modified, modified))

        self.assertTrue(self.poll(b"x" * len(b"scene-ready"), actions=[rewrite]))
        self.assertEqual(self.sleeps, 1)

    def test_missing_log_clears_marker_fragments_before_recreation(self):
        actions = [self.log.unlink, lambda: self.log.write_bytes(b"ready"),
                   lambda: self.append(b"\nscene-ready")]
        self.assertTrue(self.poll(b"XCTest output\nscene-", actions=actions))
        self.assertEqual(self.sleeps, 3)

    def test_new_generation_is_scanned_from_the_beginning(self):
        for change in (self.replace, self.log.write_bytes):
            with self.subTest(change=change.__name__):
                self.assertTrue(self.poll(b"old log\n" * 100,
                                          actions=[lambda: change(b"scene-ready")]))
                self.assertEqual(self.sleeps, 1)

    def test_large_static_log_is_not_reread_on_each_poll(self):
        data = b"x" * (8 * 1024 * 1024)
        self.assertFalse(self.poll(data))
        self.assertEqual(self.sleeps, 300)
        self.assertLessEqual(self.bytes_read, len(data) * 2)

    def test_growing_log_reads_scale_with_total_bytes_instead_of_poll_count(self):
        initial = b"x" * (1024 * 1024)
        chunk = b"y" * (16 * 1024)
        actions = [lambda: self.append(chunk)] * 299
        self.assertFalse(self.poll(initial, actions=actions))
        self.assertEqual(self.sleeps, 300)
        self.assertLessEqual(self.bytes_read, (len(initial) + len(chunk) * len(actions)) * 2)


if __name__ == "__main__":
    unittest.main()
