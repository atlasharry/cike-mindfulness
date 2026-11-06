#!/usr/bin/env python3
"""Record an actual simulator display after a named XCTest screenshot marker."""
import argparse
import os
from pathlib import Path
import select
import signal
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument("--log", required=True)
parser.add_argument("--marker", required=True)
parser.add_argument("--device", required=True)
parser.add_argument("--output", required=True)
parser.add_argument("--duration", type=float, default=7.5)
args = parser.parse_args()
log = Path(args.log)
deadline = time.monotonic() + 60
while time.monotonic() < deadline:
    if log.exists() and args.marker in log.read_text(errors="replace"):
        break
    time.sleep(0.2)
else:
    raise SystemExit("XCTest scene marker did not arrive within 60 seconds")
out = Path(args.output)
out.parent.mkdir(parents=True, exist_ok=True)
proc = subprocess.Popen(
    ["xcrun", "simctl", "io", args.device, "recordVideo", "--display=primary",
     "--codec=h264", "--force", str(out)],
    stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
try:
    deadline = time.monotonic() + 20
    recording = False
    while time.monotonic() < deadline and proc.poll() is None:
        if select.select([proc.stderr], [], [], 0.25)[0]:
            line = proc.stderr.readline()
            if "Recording started" in line:
                recording = True
                break
    if not recording:
        raise RuntimeError("Simulator did not confirm recording started")
    time.sleep(args.duration)
    proc.send_signal(signal.SIGINT)
    stdout, stderr = proc.communicate(timeout=15)
    if proc.returncode != 0 or not out.exists() or out.stat().st_size == 0:
        raise RuntimeError(f"Recording failed ({proc.returncode}): {stderr}")
    print(f"Recorded actual simulator: {out.resolve()} ({out.stat().st_size} bytes)")
finally:
    if proc.poll() is None:
        proc.terminate()
        proc.communicate(timeout=10)
