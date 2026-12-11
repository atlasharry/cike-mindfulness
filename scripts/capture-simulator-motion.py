#!/usr/bin/env python3
"""Record an actual simulator display after a named XCTest screenshot marker."""
import argparse
import codecs
import io
import locale
import math
import os
from pathlib import Path
import select
import signal
import subprocess
import tempfile
import time


def positive_duration(value):
    try:
        duration = float(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("duration must be a finite positive number") from error
    if not math.isfinite(duration) or duration <= 0:
        raise argparse.ArgumentTypeError("duration must be a finite positive number")
    return duration


def scene_marker(value):
    if not value.strip():
        raise argparse.ArgumentTypeError("provide a non-blank scene marker")
    return value


def wait_for_scene_marker(log, marker):
    """Scan appended text, restarting after observed rotation or truncation."""
    identity = None
    modified = None
    offset = 0
    pending = ""
    overlap = len(marker) - 1
    encoding = locale.getpreferredencoding(False)
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline:
        try:
            with log.open("rb") as source:
                status = os.fstat(source.fileno())
                current_identity = (status.st_dev, status.st_ino)
                rewritten = status.st_size == offset and status.st_mtime_ns != modified
                if current_identity != identity or status.st_size < offset or rewritten:
                    identity = current_identity
                    offset = 0
                    pending = ""
                    decoder = io.IncrementalNewlineDecoder(
                        codecs.getincrementaldecoder(encoding)(errors="replace"), translate=True)
                modified = status.st_mtime_ns
                source.seek(offset)
                remaining = status.st_size - offset
                while remaining:
                    chunk = source.read(min(65536, remaining))
                    if not chunk:
                        break
                    offset += len(chunk)
                    remaining -= len(chunk)
                    text = pending + decoder.decode(chunk)
                    if marker in text:
                        return
                    pending = text[-overlap:] if overlap else ""
                # Match read_text's current EOF view (including replacement of
                # incomplete characters) without retaining that temporary flush.
                state = decoder.getstate()
                ending = decoder.decode(b"", final=True)
                decoder.setstate(state)
                if marker in pending + ending:
                    return
        except FileNotFoundError:
            identity = None
        time.sleep(0.2)
    raise SystemExit("XCTest scene marker did not arrive within 60 seconds")


parser = argparse.ArgumentParser()
parser.add_argument("--log", required=True)
parser.add_argument("--marker", required=True, type=scene_marker)
parser.add_argument("--device", required=True)
parser.add_argument("--output", required=True)
parser.add_argument("--duration", type=positive_duration, default=7.5)
args = parser.parse_args()
log = Path(args.log)
wait_for_scene_marker(log, args.marker)
out = Path(args.output)
out.parent.mkdir(parents=True, exist_ok=True)
# Keep the original filename for simctl's media-type detection. A private
# sibling directory provides a fresh output on the same filesystem for replace.
with tempfile.TemporaryDirectory(prefix=".cike-motion-", dir=out.parent) as staging:
    staged = Path(staging) / out.name
    proc = subprocess.Popen(
        ["xcrun", "simctl", "io", args.device, "recordVideo", "--display=primary",
         "--codec=h264", "--force", str(staged)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        deadline = time.monotonic() + 20
        recording = False
        ready_marker = b"Recording started"
        pending = b""
        while time.monotonic() < deadline and proc.poll() is None:
            if select.select([proc.stderr], [], [], 0.25)[0]:
                # Read available bytes: readline can buffer the ready line beyond
                # select's view, or block past the deadline on a partial line.
                chunk = os.read(proc.stderr.fileno(), 4096)
                if not chunk:
                    break
                pending += chunk
                if ready_marker in pending:
                    recording = True
                    break
                pending = pending[-(len(ready_marker) - 1):]
        if not recording:
            raise RuntimeError("Simulator did not confirm recording started")
        time.sleep(args.duration)
        proc.send_signal(signal.SIGINT)
        stdout, stderr = proc.communicate(timeout=15)
        if proc.returncode != 0 or not staged.is_file() or staged.stat().st_size == 0:
            raise RuntimeError(f"Recording failed ({proc.returncode}): {stderr}")
        os.replace(staged, out)
        print(f"Recorded actual simulator: {out.resolve()} ({out.stat().st_size} bytes)")
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.communicate(timeout=10)
            except subprocess.TimeoutExpired:
                # Escalate only our recorder, with a bound on the final reap as well.
                proc.kill()
                proc.communicate(timeout=5)
