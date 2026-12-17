#!/usr/bin/env python3
"""Explicit, bounded manual probe of one assigned simulator app. Never builds/boots devices.

The matching native target must be built separately after source/device assignment.
The wrapper patches a COPY of .xctestrun, samples public host ps counters, and optionally
attaches Time Profiler to the exact app PID. No all-process tracing or permission bypass.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import math
import os
from pathlib import Path
import plistlib
import signal
import statistics
import subprocess
import sys
import time
from xml.parsers.expat import ExpatError

ROOT = Path(__file__).resolve().parents[1]
TARGET = 'ManualPerformanceTests'
BUNDLE = 'com.local.cikemindfulness'
EVENT_PREFIX = 'MINDFUL_PROBE_EVENT '
MODES = {
    'profile': (300, 30, 'testFiveMinuteActiveFrozenActiveProfile'),
    'longstay': (3600, 0, 'testSixtyMinuteUntimedForegroundStay'),
}
CRITICAL_SOURCES = {
    'App/UI/PresenceField.swift', 'App/UI/LakeLandscape.swift', 'Shared/Visuals/Silk.swift',
    'Shared/Core/PresenceRhythm.swift', 'App/UI/ContactSurface.swift',
    'App/Services/MotionDriver.swift', 'App/UI/PracticeView.swift',
    'App/UI/RootView.swift', 'App/State/AppModel.swift', 'Shared/Resources/practices.json',
}


def utc_now():
    return datetime.now(timezone.utc)


def validate_request(opt_in, mode, duration, deadline, now):
    if not opt_in:
        raise ValueError('Explicit --opt-in is required; no app/device action was taken.')
    expected, warmup, _ = MODES[mode]
    if duration != expected:
        raise ValueError(f'{mode} requires explicit --duration {expected}.')
    if deadline.utcoffset() is None:
        raise ValueError('Latest end must include a timezone offset.')
    budget = duration + warmup + 240  # startup/history plus a 120-second emergency-cleanup reserve
    if (deadline - now).total_seconds() <= budget:
        raise ValueError(f'Insufficient window: need {budget} seconds before the hard latest end.')
    return budget


def cpu_seconds(value):
    """Parse public macOS ps cumulative TIME, not its decaying %CPU estimate."""
    days = 0
    if '-' in value:
        day, value = value.split('-', 1)
        days = int(day)
    parts = [float(x) for x in value.split(':')]
    if len(parts) == 2:
        return days * 86400 + parts[0] * 60 + parts[1]
    if len(parts) == 3:
        return days * 86400 + parts[0] * 3600 + parts[1] * 60 + parts[2]
    raise ValueError(f'Unexpected ps TIME: {value!r}')


def replace_testroot(value, original_root):
    if isinstance(value, str):
        return value.replace('__TESTROOT__', str(original_root))
    if isinstance(value, list):
        return [replace_testroot(x, original_root) for x in value]
    if isinstance(value, dict):
        return {k: replace_testroot(v, original_root) for k, v in value.items()}
    return value


def prepare_xctestrun(document, original_root, mode, duration, deadline, budget):
    """Retain only the isolated manual target; support Xcode v1 and v2 schemas."""
    data = replace_testroot(document, original_root)
    matches = []
    if 'TestConfigurations' in data:
        configurations = []
        for configuration in data['TestConfigurations']:
            targets = [t for t in configuration.get('TestTargets', []) if t.get('BlueprintName') == TARGET]
            if targets:
                configuration['TestTargets'] = targets
                configurations.append(configuration)
                matches.extend(targets)
        data['TestConfigurations'] = configurations
    else:
        keep = {k: v for k, v in data.items() if k.startswith('__')}
        for key, value in data.items():
            if isinstance(value, dict) and (key == TARGET or value.get('BlueprintName') == TARGET):
                keep[key] = value
                matches.append(value)
        data = keep
    if len(matches) != 1 or not matches[0].get('IsUITestBundle'):
        raise ValueError('Expected exactly one prebuilt ManualPerformanceTests UI-test target.')
    target = matches[0]
    env = target.setdefault('EnvironmentVariables', {})
    env.update({
        'MINDFUL_PERF_OPT_IN': '1', 'MINDFUL_PERF_MODE': mode,
        'MINDFUL_PERF_DURATION_SECONDS': str(duration),
        'MINDFUL_PERF_DEADLINE_EPOCH': str(deadline.timestamp()), 'NSUnbufferedIO': 'YES',
    })
    target['TestTimeoutsEnabled'] = True
    target['DefaultTestExecutionTimeAllowance'] = budget
    target['MaximumTestExecutionTimeAllowance'] = budget
    return data, target


def source_hashes(manifest_path):
    document = json.loads(manifest_path.read_text())
    expected = document.get('files', {})
    if not CRITICAL_SOURCES.issubset(expected):
        raise ValueError('Source manifest is missing required production files.')
    actual = {}
    for name, metadata in expected.items():
        file = (ROOT / name).resolve()
        if not file.is_relative_to(ROOT):
            raise ValueError(f'Source manifest path escapes the project: {name}')
        digest = hashlib.sha256(file.read_bytes()).hexdigest()
        if digest != metadata['sha256']:
            raise ValueError(f'Source freeze mismatch before launch: {name}')
        actual[name] = digest
    for name in ['scripts/performance-probe.py', 'Tests/ManualPerformanceTests/PracticePerformanceTests.swift']:
        actual[name] = hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
    return actual


def command(args, timeout=15):
    result = subprocess.run(args, cwd=ROOT, text=True, capture_output=True, timeout=timeout, env={**os.environ, "LC_ALL": "C"})
    if result.returncode != 0:
        raise RuntimeError(f'{args[0]} exited {result.returncode}: {result.stderr.strip()[:1000]}')
    return result.stdout.strip()


def check_device(device):
    listing = json.loads(command(['xcrun', 'simctl', 'list', 'devices', '--json']))
    match = [d for group in listing['devices'].values() for d in group if d['udid'].lower() == device.lower()]
    if (len(match) != 1 or match[0]['state'] != 'Booted' or not match[0].get('isAvailable', False)
            or not match[0].get('deviceTypeIdentifier', '').startswith('com.apple.CoreSimulator.SimDeviceType.iPhone-')):
        raise ValueError('Select an available, already booted iPhone simulator.')

    setting = subprocess.run(
        ['xcrun', 'simctl', 'spawn', device, 'defaults', 'read', 'com.apple.Accessibility', 'ReduceMotionEnabled'],
        cwd=ROOT, text=True, capture_output=True, timeout=15, env={**os.environ, 'LC_ALL': 'C'})
    missing_setting = {
        "Error: Could not find key 'ReduceMotionEnabled' in domain 'com.apple.Accessibility'.",
        "Error: Domain 'com.apple.Accessibility' not found.",
    }
    defaulted = setting.returncode == 1 and setting.stderr.strip() in missing_setting
    if setting.returncode != 0 and not defaulted:
        raise RuntimeError(f'Could not read Reduce Motion: {setting.stderr.strip()[:1000]}')
    reduce_motion = '0' if defaulted else setting.stdout.strip()
    content_size = command(['xcrun', 'simctl', 'ui', device, 'content_size'])
    if reduce_motion.strip() != '0':
        raise ValueError('Real OS Reduce Motion must be OFF before an active-art probe; no setting was changed.')
    if content_size.startswith('accessibility-'):
        raise ValueError('Accessibility text size intentionally hides artwork. Assign a normal-text-size device; no setting was changed.')
    return {'device': device, 'reduce_motion': reduce_motion, 'reduce_motion_defaulted': defaulted, 'content_size': content_size,
            'appearance': command(['xcrun', 'simctl', 'ui', device, 'appearance'])}


def app_pid(device, allow_missing=False):
    app_path = command(['xcrun', 'simctl', 'get_app_container', device, BUNDLE, 'app'])
    executable = app_path + '/NowMindful'
    matches = []
    for line in command(['ps', '-axo', 'pid=,command=']).splitlines():
        parts = line.strip().split(None, 1)
        if len(parts) == 2 and (parts[1] == executable or parts[1].startswith(executable + ' ')):
            matches.append(int(parts[0]))
    if not matches and allow_missing:
        return None, executable
    if len(matches) != 1:
        raise RuntimeError(f'Expected one exact app executable on assigned device; found {len(matches)}.')
    return matches[0], executable


def process_sample(pid, executable):
    raw = command(['ps', '-p', str(pid), '-o', 'pid=,pcpu=,rss=,time=,etime=,command='], timeout=5)
    fields = raw.split(None, 5)
    if len(fields) != 6 or int(fields[0]) != pid or not (fields[5] == executable or fields[5].startswith(executable + ' ')):
        raise RuntimeError('App PID/executable changed; refusing to follow a replacement or another process.')
    return {'epoch_seconds': time.time(), 'host_monotonic_seconds': time.monotonic(), 'pid': pid,
            'ps_cpu_percent': float(fields[1]), 'rss_bytes': int(fields[2]) * 1024,
            'cpu_time_seconds': cpu_seconds(fields[3]), 'ps_elapsed': fields[4], 'executable': executable}


def stop_process(process, first_signal=signal.SIGINT, grace=15):
    if process is None or process.poll() is not None:
        return
    process.send_signal(first_signal)
    try:
        process.wait(timeout=grace)
    except subprocess.TimeoutExpired:
        process.terminate()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=5)


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + '\n')


COUNTER_INTERVAL_SECONDS = 15.0
MAX_COUNTER_GAP_SECONDS = 22.5
MAX_FOREGROUND_GAP_SECONDS = 10.0
PHASE_MARGIN_SECONDS = 5.0


def finite_number(value):
    try:
        number = float(value)
        return number if math.isfinite(number) else None
    except (TypeError, ValueError):
        return None


def foreground_coverage(start, end, events):
    observations = sorted((e for e in events if e.get('kind') == 'foreground-state'
        and finite_number(e.get('epoch_seconds')) is not None
        and start <= float(e['epoch_seconds']) <= end), key=lambda e: e['epoch_seconds'])
    times = [float(e['epoch_seconds']) for e in observations]
    gaps = ([times[0] - start, end - times[-1]] + [b-a for a,b in zip(times,times[1:])]) if times else []
    invalid = any(e.get('is_foreground') is not True for e in observations)
    maximum = max(gaps) if gaps else None
    return {'valid': bool(times) and not invalid and maximum <= MAX_FOREGROUND_GAP_SECONDS,
            'observation_count': len(times), 'observed_nonforeground': invalid,
            'maximum_observation_or_edge_gap_seconds': maximum,
            'limit_seconds': MAX_FOREGROUND_GAP_SECONDS,
            'boundary': 'Sampled public app.state only; not continuous proof of every SwiftUI scene transition.'}


def native_phase(name, expected_seconds, events):
    starts = [e for e in events if e.get('kind') == 'phase-start' and e.get('phase') == name]
    ends = [e for e in events if e.get('kind') == 'phase-end' and e.get('phase') == name]
    issues = []
    if len(starts) != 1 or len(ends) != 1:
        issues.append('Expected exactly one native phase start/end pair.')
    start = finite_number(starts[0].get('epoch_seconds')) if starts else None
    end = finite_number(ends[0].get('epoch_seconds')) if ends else None
    actual = finite_number(ends[0].get('actual_seconds')) if ends else None
    if start is None or end is None or end <= start:
        issues.append('Missing or invalid native phase timestamps.')
    if not starts or finite_number(starts[0].get('planned_seconds')) != expected_seconds:
        issues.append('Native planned duration differs from the approved protocol.')
    if actual is None or actual < expected_seconds - 0.1:
        issues.append('Native monotonic phase duration is missing or too short.')
    if start is not None and end is not None and actual is not None and abs((end-start)-actual) > 2:
        issues.append('Native wall and monotonic phase durations disagree by over two seconds.')
    return {'phase': name, 'start_epoch': start, 'end_epoch': end,
            'expected_seconds': expected_seconds, 'actual_seconds': actual, 'issues': issues}


def check_windows(events):
    result = []
    for prefix in ('cue-check', 'art-check'):
        pending = None
        for event in events:
            stamp = finite_number(event.get('epoch_seconds'))
            if stamp is None:
                continue
            if event.get('kind') == prefix + '-start':
                pending = stamp
            elif event.get('kind') == prefix + '-end' and pending is not None:
                result.append((pending-2, stamp+2))
                pending = None
    return result


def summarize_resources(samples, events=None, mode=None):
    """Qualify counters using native timestamps, never the wrapper's receipt-time phase labels."""
    events = events or []
    phases = []
    if mode == 'profile':
        phases = [native_phase(n, duration, events) for n,duration in
                  [('moving-1',120),('frozen',60),('moving-2',120)]]
    elif mode == 'longstay':
        phases = [native_phase('longstay',3600,events)]
    windows = []
    for phase in phases:
        start, end = phase['start_epoch'], phase['end_epoch']
        if mode == 'longstay':
            spans = [(f'longstay-quarter-{i+1}', start+i*900 if start is not None else None,
                      start+(i+1)*900 if start is not None else None) for i in range(4)]
        else:
            spans = [(phase['phase'], start, end)]
        for name, left, right in spans:
            windows.append({'name': name, 'native_phase': phase['phase'], 'phase_issues': list(phase['issues']),
                'start_epoch': left+PHASE_MARGIN_SECONDS if left is not None else None,
                'end_epoch': right-PHASE_MARGIN_SECONDS if right is not None else None})
    valid_samples, invalid_samples = [], []
    for index, sample in enumerate(samples):
        keys = ['epoch_seconds','host_monotonic_seconds','cpu_time_seconds','rss_bytes','pid']
        numbers = {key: finite_number(sample.get(key)) for key in keys}
        if any(value is None for value in numbers.values()) or numbers['rss_bytes'] < 0 or numbers['pid'] <= 0:
            invalid_samples.append({'sample_index': index, 'reason': 'Invalid/missing counter fields.'})
        else:
            valid_samples.append((index,{**sample, **numbers}))
    noise = check_windows(events)
    intervals = []
    for (index_a,a),(index_b,b) in zip(valid_samples,valid_samples[1:]):
        left, right = float(a['epoch_seconds']), float(b['epoch_seconds'])
        wall = float(b['host_monotonic_seconds'])-float(a['host_monotonic_seconds'])
        cpu = float(b['cpu_time_seconds'])-float(a['cpu_time_seconds'])
        reasons = []
        if a['pid'] != b['pid']: reasons.append('PID changed.')
        if wall <= 0 or cpu < 0 or right <= left: reasons.append('Nonmonotonic CPU/time counters.')
        if wall > MAX_COUNTER_GAP_SECONDS or right-left > MAX_COUNTER_GAP_SECONDS:
            reasons.append('Counter interval exceeds the 22.5-second gap limit.')
        if abs((right-left)-wall) > 2: reasons.append('Host wall/monotonic interval disagreement.')
        matches = [w for w in windows if w['start_epoch'] is not None and w['end_epoch'] is not None
                   and left >= w['start_epoch'] and right <= w['end_epoch']]
        window = matches[0]['name'] if len(matches) == 1 else None
        if window is None: reasons.append('Not wholly inside one trimmed native window.')
        foreground = foreground_coverage(left,right,events) if right > left else {'valid':False}
        if not foreground['valid']: reasons.append('Insufficient or nonforeground app.state observations.')
        noisy = any(left < finish and right > begin for begin,finish in noise)
        intervals.append({'sample_indices':[index_a,index_b], 'start_epoch':left,'end_epoch':right,
            'host_one_core_equivalent_percent':100*cpu/wall if wall > 0 and cpu >= 0 else None,
            'window':window,'accepted':not reasons,'rejection_reasons':reasons,
            'overlaps_native_check':noisy,'foreground_coverage':foreground})
    for window in windows:
        start,end = window['start_epoch'],window['end_epoch']
        reasons = list(window['phase_issues'])
        if start is None or end is None or end <= start:
            window.update({'valid':False,'reasons':reasons+['No usable native interior window.']})
            continue
        points = [s for _,s in valid_samples if start <= s['epoch_seconds'] <= end]
        times = sorted(float(s['epoch_seconds']) for s in points)
        required_points = max(3, math.floor((end-start)/COUNTER_INTERVAL_SECONDS)-1)
        gaps = ([times[0]-start,end-times[-1]]+[b-a for a,b in zip(times,times[1:])]) if times else []
        maximum = max(gaps) if gaps else None
        accepted = [i for i in intervals if i['accepted'] and i['window'] == window['name']]
        quiet = [i for i in accepted if not i['overlaps_native_check']]
        required_quiet = 12 if mode == 'longstay' else 2
        state = foreground_coverage(start,end,events)
        if len(points) < required_points: reasons.append('Too few counter samples for this interior duration.')
        if maximum is None or maximum > MAX_COUNTER_GAP_SECONDS: reasons.append('Counter coverage has a missing edge or excessive gap.')
        if len(accepted) < required_points-1: reasons.append('Too few valid CPU intervals wholly within this window.')
        if len(quiet) < required_quiet: reasons.append('Insufficient CPU intervals outside native cue/art checks.')
        if len({s['pid'] for s in points}) != 1: reasons.append('Window is not from exactly one PID.')
        if not state['valid']: reasons.append('Foreground observation coverage is invalid.')
        rss = [s['rss_bytes'] for s in points]
        window.update({'valid':not reasons,'reasons':reasons,'sample_count':len(points),
            'required_sample_count':required_points,'accepted_cpu_interval_count':len(accepted),
            'quiet_cpu_interval_count':len(quiet),'required_quiet_interval_count':required_quiet,
            'maximum_counter_or_edge_gap_seconds':maximum,
            'observed_counter_span_fraction':(times[-1]-times[0])/(end-start) if len(times)>1 else 0,
            'foreground_coverage':state,
            'rss_min_bytes':min(rss) if rss else None,'rss_max_bytes':max(rss) if rss else None,
            'rss_median_bytes':statistics.median(rss) if rss else None,
            'quiet_host_cpu_percent_median':statistics.median(i['host_one_core_equivalent_percent'] for i in quiet) if quiet else None})
    valid = bool(windows) and all(w['valid'] for w in windows)
    return {'resource_evidence_valid':valid,
        'resource_evidence_status':'adequate-sampled-coverage' if valid else ('partial' if valid_samples else 'unavailable'),
        'mode':mode,'sample_count':len(samples),'invalid_samples':invalid_samples,'native_phases':phases,
        'windows':windows,'all_cpu_intervals':intervals,
        'sampling_protocol':{'counter_interval_seconds':15,'max_counter_gap_seconds':22.5,
            'foreground_interval_seconds':5,'max_foreground_gap_seconds':10,'phase_margin_seconds':5,
            'longstay_quarters_seconds':900,'native_check_noise_margin_seconds':2},
        'boundary':'Host-process counters with sampled public app.state. Adequate coverage is not continuous scene verification, GPU/battery data, or proof of a leak. No startup/teardown RSS is used for a settled-growth conclusion.'}


def cleanup_exact_app(device, launched_pid, executable):
    current_pid, current_executable = app_pid(device, allow_missing=True)
    if current_pid is None:
        return
    if current_pid != launched_pid or current_executable != executable:
        raise RuntimeError('Cleanup refused to terminate a replacement app process.')
    command(['xcrun','simctl','terminate',device,BUNDLE], timeout=8)


def finalize_run(*, out, before, device, launched, launched_pid, executable, trace, test,
                 previous_handlers, samples, events, mode, trace_state, completed,
                 measurement_complete, deadline, errors):
    """Attempt every finalization stage independently, including after command timeouts."""
    def attempt(label, action):
        try:
            return True, action()
        except Exception as error:
            errors.append(f'{label}: {type(error).__name__}: {error}')
            return False, None
    try:
        attempt('stop profiler', lambda: stop_process(trace, grace=10))
        attempt('stop xcodebuild', lambda: stop_process(test, grace=10))
        if launched and launched_pid is not None:
            attempt('exact app cleanup', lambda: cleanup_exact_app(device,launched_pid,executable))
    finally:
        for signum,handler in previous_handlers.items():
            attempt('restore signal handler', lambda s=signum,h=handler: signal.signal(s,h))
    after = {}
    for name in before:
        ok,digest = attempt('source hash '+name, lambda n=name: hashlib.sha256((ROOT/n).read_bytes()).hexdigest())
        after[name] = digest if ok else None
    changes = [name for name in before if before[name] != after[name]]
    if changes: errors.append('Sources changed/unreadable during probe: '+', '.join(changes))
    attempt('write source-after', lambda: write_json(out/'source-after.json',{'hashes':after,'changed':changes}))
    ok,summary = attempt('qualify resource evidence', lambda: summarize_resources(samples,events,mode))
    if not ok:
        summary = {'resource_evidence_valid':False,'resource_evidence_status':'unavailable','reason':'Resource finalization failed.'}
    attempt('write resource summary', lambda: write_json(out/'resource-summary.json',summary))
    attempt('write trace status', lambda: write_json(out/'trace-status.json',trace_state))
    native_valid = bool(completed and measurement_complete and test is not None and test.returncode == 0)
    resource_valid = summary['resource_evidence_valid']
    status = {'completed_native_protocol':completed,'measurement_complete':measurement_complete,
        'native_protocol_valid':native_valid,'resource_evidence_valid':resource_valid,
        'resource_evidence_status':summary['resource_evidence_status'],
        'performance_evidence_valid':bool(native_valid and resource_valid and not errors),
        'xcodebuild_exit_code':test.returncode if test else None,'launched_app':launched,
        'profiling_status':trace_state['status'],'resource_sample_count':len(samples),'errors':errors,
        'finished_at':utc_now().isoformat(),'latest_end':deadline.isoformat()}
    wrote,_ = attempt('write final status', lambda: write_json(out/'status.json',status))
    if not wrote:
        status['performance_evidence_valid'] = False
        print(json.dumps(status),file=sys.stderr)
    return status


def parser():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--opt-in', action='store_true')
    p.add_argument('--mode', required=True, choices=MODES)
    p.add_argument('--duration', required=True, type=int)
    p.add_argument('--device', required=True)
    p.add_argument('--xctestrun', required=True, type=Path)
    p.add_argument('--source-manifest', required=True, type=Path)
    p.add_argument('--output', required=True, type=Path)
    p.add_argument('--latest-end', required=True, help='Absolute end time for this run, including a timezone offset.')
    p.add_argument('--plan-only', action='store_true', help='Validate local inputs and print plan; no device command, app launch, output write or profiling.')
    return p


def main(argv=None):
    args = parser().parse_args(argv)
    deadline = datetime.fromisoformat(args.latest_end.replace('Z', '+00:00'))
    budget = validate_request(args.opt_in, args.mode, args.duration, deadline, utc_now())
    before = source_hashes(args.source_manifest.resolve())
    run_path = args.xctestrun.resolve()
    prepared, target = prepare_xctestrun(plistlib.loads(run_path.read_bytes()), run_path.parent,
                                        args.mode, args.duration, deadline, budget)
    app_path = target.get('UITargetAppPath')
    if not isinstance(app_path, str) or not app_path.strip():
        raise ValueError('Prebuilt UI-test target must declare a non-empty UITargetAppPath.')
    app_bundle = Path(app_path)
    if not app_bundle.is_dir():
        raise ValueError('Prebuilt target app bundle is missing; wrapper does not build it.')
    try:
        app_info = plistlib.loads((app_bundle / 'Info.plist').read_bytes())
    except (OSError, plistlib.InvalidFileException, ExpatError, ValueError) as error:
        raise ValueError('Prebuilt target app must contain a readable, valid Info.plist.') from error
    if not isinstance(app_info, dict) or app_info.get('CFBundleIdentifier') != BUNDLE:
        raise ValueError(f'Prebuilt target app must declare CFBundleIdentifier {BUNDLE}.')
    if app_info.get('CFBundleExecutable') != 'NowMindful':
        raise ValueError('Prebuilt target app must declare CFBundleExecutable NowMindful.')
    if not (app_bundle / 'NowMindful').is_file():
        raise ValueError('Prebuilt target app executable NowMindful is missing; wrapper does not build it.')
    plan = {'mode': args.mode, 'duration_seconds': args.duration, 'warmup_seconds': MODES[args.mode][1],
            'execution_timeout_seconds': budget, 'latest_end': deadline.isoformat(), 'device': args.device,
            'only_test': TARGET + '/PracticePerformanceTests/' + MODES[args.mode][2],
            'app_bundle': str(app_bundle), 'source_count': len(before), 'profile_template': 'Time Profiler' if args.mode == 'profile' else None}
    if args.plan_only:
        print(json.dumps(plan, indent=2))
        return 0
    device_state = check_device(args.device)  # read-only; reached only after explicit local guards
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    write_json(out / 'plan.json', plan)
    write_json(out / 'device-before.json', device_state)
    write_json(out / 'source-before.json', before)
    write_json(out / 'build-provenance.json', {str(p.relative_to(app_bundle)): hashlib.sha256(p.read_bytes()).hexdigest()
        for p in app_bundle.rglob('*') if p.is_file() and (p.suffix in {'.dylib', '.metallib', '.json', '.plist', '.car'} or p.name == 'NowMindful')})
    prepared_path = out / 'ManualPerformance.xctestrun'
    prepared_path.write_bytes(plistlib.dumps(prepared))
    test_command = ['xcodebuild', '-xctestrun', str(prepared_path), '-destination', f'platform=iOS Simulator,id={args.device}',
        '-parallel-testing-enabled', 'NO', '-resultBundlePath', str(out / 'Results.xcresult'),
        '-test-timeouts-enabled', 'YES', '-default-test-execution-time-allowance', str(budget),
        '-maximum-test-execution-time-allowance', str(budget), '-only-testing:' + plan['only_test'], 'test-without-building']
    write_json(out / 'commands.json', {'xcodebuild': test_command})
    test = trace = None
    launched = False
    measurement_complete = completed = False
    pid = executable = None
    launched_pid = None
    phase = 'startup'
    events, samples = [], []
    errors = []
    trace_state = {'status': 'not-requested' if args.mode == 'longstay' else 'awaiting-native-ready'}
    started = time.monotonic()
    next_sample = started
    read_offset = 0
    pending = ''
    seen_event_lines = set()
    interrupted = False

    def interrupt(signum, frame):
        nonlocal interrupted
        interrupted = True

    previous_handlers = {s: signal.signal(s, interrupt) for s in (signal.SIGINT, signal.SIGTERM)}
    try:
        with (out / 'test.log').open('w') as test_log, (out / 'trace.log').open('w') as trace_log, \
             (out / 'events.jsonl').open('w') as event_log, (out / 'resources.jsonl').open('w') as resource_log:
            test = subprocess.Popen(test_command, cwd=ROOT, stdout=test_log, stderr=subprocess.STDOUT)
            while True:
                # Reserve 120 seconds for bounded process shutdown and artifact finalization.
                if interrupted or utc_now().timestamp() >= deadline.timestamp() - 120 or time.monotonic() - started > budget:
                    errors.append('Interrupted or deadline/allowance reached; partial evidence only.')
                    break
                with (out / 'test.log').open(errors='replace') as read_log:
                    read_log.seek(read_offset)
                    pending += read_log.read()
                    read_offset = read_log.tell()
                lines = pending.split('\n')
                pending = lines.pop()
                for line in lines:
                    if EVENT_PREFIX not in line:
                        continue
                    text = line.split(EVENT_PREFIX, 1)[1].strip()
                    if text in seen_event_lines:
                        continue
                    seen_event_lines.add(text)
                    try:
                        item = json.loads(text)
                    except json.JSONDecodeError:
                        errors.append('Malformed native probe event: ' + text[:200])
                        continue
                    events.append(item)
                    event_log.write(json.dumps(item, ensure_ascii=False) + '\n'); event_log.flush()
                    kind = item.get('kind')
                    if kind == 'app-launched':
                        launched = True
                        pid, executable = app_pid(args.device)
                        launched_pid = pid
                        runtime = {}
                        installed_bundle = Path(executable).parent
                        for name in ['NowMindful', 'NowMindful.debug.dylib', 'default.metallib']:
                            expected_file = app_bundle / name
                            if expected_file.is_file():
                                installed_file = installed_bundle / name
                                expected_hash = hashlib.sha256(expected_file.read_bytes()).hexdigest()
                                installed_hash = hashlib.sha256(installed_file.read_bytes()).hexdigest()
                                runtime[name] = {'expected_sha256': expected_hash, 'installed_sha256': installed_hash}
                                if installed_hash != expected_hash:
                                    raise RuntimeError(f'Installed app differs from supplied build: {name}')
                        write_json(out / 'runtime-binary-provenance.json', runtime)
                        write_json(out / 'attached-process.json', {'pid': pid, 'executable': executable, 'device': args.device})
                        next_sample = time.monotonic()
                    elif kind == 'ready':
                        phase = 'warmup' if args.mode == 'profile' else 'longstay'
                        if args.mode == 'profile' and pid is not None and trace is None and trace_state['status'] == 'awaiting-native-ready':
                            # Revalidate exact path/PID immediately before attaching.
                            process_sample(pid, executable)
                            trace_command = ['xcrun', 'xctrace', 'record', '--template', 'Time Profiler',
                                '--device', args.device, '--attach', str(pid), '--time-limit', '420s',
                                '--output', str(out / 'TimeProfiler.trace')]
                            write_json(out / 'trace-command.json', trace_command)
                            try:
                                trace = subprocess.Popen(trace_command, cwd=ROOT, stdout=trace_log, stderr=subprocess.STDOUT)
                                trace_state = {'status': 'requested', 'pid': pid, 'executable': executable}
                            except OSError as error:
                                trace_state = {'status': 'unavailable', 'reason': str(error)}
                    elif kind == 'phase-start':
                        phase = item['phase']
                    elif kind == 'phase-end':
                        phase = 'transition'
                    elif kind == 'measurement-complete':
                        measurement_complete = True
                        phase = 'post-measurement'
                        stop_process(trace, grace=15)
                    elif kind == 'probe-complete':
                        completed = True
                    elif kind == 'app-terminated':
                        pid = None
                if trace is not None and trace.poll() is not None and trace_state['status'] == 'requested':
                    has_trace = (out / 'TimeProfiler.trace').exists()
                    acceptable_exit = trace.returncode in (0, 130, -signal.SIGINT)
                    trace_state = {'status': 'recording-finished-unreviewed' if has_trace and acceptable_exit else 'unavailable',
                                   'exit_code': trace.returncode, 'pid': trace_state.get('pid'),
                                   'note': 'A trace path alone does not prove useful samples. Inspect exported tables; permission/attach failures do not trigger permission grants. Public ps sampling continues.'}
                if pid is not None and time.monotonic() >= next_sample and not completed:
                    try:
                        sample = process_sample(pid, executable)
                        sample['phase'] = phase
                        samples.append(sample)
                        resource_log.write(json.dumps(sample) + '\n'); resource_log.flush()
                    except RuntimeError as error:
                        if not measurement_complete:
                            errors.append(str(error))
                            break
                        pid = None
                    next_sample = time.monotonic() + 15
                if test.poll() is not None:
                    # Drain trailing native completion/teardown events written just before exit.
                    if (out / 'test.log').stat().st_size > read_offset:
                        continue
                    break
                time.sleep(0.5)
    except Exception as error:
        errors.append(f'{type(error).__name__}: {error}')
    finally:
        final_status = finalize_run(out=out, before=before, device=args.device, launched=launched,
            launched_pid=launched_pid, executable=executable, trace=trace, test=test,
            previous_handlers=previous_handlers, samples=samples, events=events, mode=args.mode,
            trace_state=trace_state, completed=completed, measurement_complete=measurement_complete,
            deadline=deadline, errors=errors)
    if (out / 'TimeProfiler.trace').exists() and utc_now().timestamp() < deadline.timestamp() - 20:
        try:
            exported = subprocess.run(['xcrun', 'xctrace', 'export', '--input', str(out / 'TimeProfiler.trace'), '--toc'],
                cwd=ROOT, text=True, capture_output=True, timeout=15)
            (out / 'trace-toc.xml').write_text(exported.stdout)
            (out / 'trace-export.log').write_text(exported.stderr)
        except (OSError, subprocess.TimeoutExpired) as error:
            (out / 'trace-export.log').write_text(str(error))
    print(str(out / 'status.json'))
    return 0 if final_status["performance_evidence_valid"] else 1


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (ValueError, OSError, RuntimeError) as error:
        print(f'Refused: {error}', file=sys.stderr)
        sys.exit(2)
