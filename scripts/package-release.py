#!/usr/bin/env python3
"""Export project sources or a prebuilt simulator app without signing or network access."""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
SOURCE_FOLDERS = ("App", "Config", "Shared", "Tests", "Widgets", "docs", "scripts", "NowMindful.xcodeproj")
PROJECT_FILES = ("Package.swift", "project.yml", "PRODUCT.md", "DESIGN.md", "README.md", ".gitignore")
IGNORED = {"xcuserdata", "__pycache__", ".DS_Store", "DerivedData", ".swiftpm"}


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def files(root):
    for path in root.rglob("*"):
        if path.is_file() and not IGNORED.intersection(path.relative_to(root).parts):
            if path.suffix not in {".pyc", ".pyo", ".xcuserstate"}:
                if path.is_symlink():
                    raise ValueError(f"Excluded external reference: {path}")
                yield path


def publish_archive(target, base, paths):
    # Verify names, bytes and permissions before publishing over a prior archive.
    contents = {str(Path(target.stem) / path.relative_to(base)): path for path in paths}
    with TemporaryDirectory(dir=target.parent) as temp:
        draft = Path(temp) / target.name
        with ZipFile(draft, "w", compression=ZIP_DEFLATED, compresslevel=8) as output:
            for name, path in sorted(contents.items()):
                output.write(path, name)
        with ZipFile(draft) as check:
            if check.testzip() is not None or set(check.namelist()) != contents.keys():
                raise ValueError("Invalid release archive")
            for name, path in contents.items():
                mode = check.getinfo(name).external_attr >> 16
                if check.read(name) != path.read_bytes() or (mode & 0o111) != (path.stat().st_mode & 0o111):
                    raise ValueError(f"Unverified file: {name}")
        os.replace(draft, target)
    print(f"{target.name}  {len(contents)} files  {target.stat().st_size} bytes  {digest(target)}")


def export_source(out):
    paths = [ROOT / name for name in PROJECT_FILES]
    design = ROOT / ".impeccable/design.json"
    if design.is_file():
        paths.append(design)
    for folder in SOURCE_FOLDERS:
        paths.extend(files(ROOT / folder))
    publish_archive(out / "此刻正念-源码.zip", ROOT, paths)


def verify_bundle(app):
    versions = []
    for part, expected_id in [(app, "com.local.cikemindfulness"),
                              (app / "PlugIns/NowMindfulWidgets.appex", "com.local.cikemindfulness.widgets")]:
        info = plistlib.loads((part / "Info.plist").read_bytes())
        if info["CFBundleSupportedPlatforms"] != ["iPhoneSimulator"] or info["CFBundleIdentifier"] != expected_id:
            raise ValueError("Only the NowMindful iPhone simulator build can be packaged.")
        executable = part / info["CFBundleExecutable"]
        if not os.access(executable, os.X_OK) or (part / (executable.name + ".debug.dylib")).exists():
            raise ValueError("Pass the optimized Release simulator product.")
        if "arm64" not in subprocess.check_output(["lipo", "-archs", executable], text=True).split():
            raise ValueError(f"Missing arm64 slice in {executable.name}")
        versions.append((info["CFBundleShortVersionString"], info["CFBundleVersion"], info["MinimumOSVersion"]))
        for name in ["practices.json", "sources.json"]:
            if digest(part / name) != digest(ROOT / "Shared/Resources" / name):
                raise ValueError(f"Stale content in {part.name}: {name}")
        if not (part / "Assets.car").is_file():
            raise ValueError(f"Missing rendered artwork in {part.name}")
        if not (part / "PrivacyInfo.xcprivacy").is_file():
            raise ValueError(f"Missing privacy manifest in {part.name}")
    clips = ROOT / "App/Guides"
    manifest = json.loads((clips / "Index.json").read_text())["tracks"]
    for practice in json.loads((app / "practices.json").read_text()):
        lines = [practice["anchorText"] + " " + practice["supportText"]]
        lines += [item["text"] for item in practice["steps"]] + [practice["closing"]]
        for i, line in enumerate(lines):
            key = f"{practice['id']}-{i}"
            if manifest.get(key) != sha256(line.encode("utf-8")).hexdigest():
                raise ValueError(f"Guide audio needs to be refreshed for {key}.")
    for name in ("soft", "deep"):
        for key in manifest:
            rel = Path(name) / f"{key}.m4a"
            if digest(app / "Guides" / rel) != digest(clips / rel):
                raise ValueError(f"The guide audio file does not match the source: {rel}")
    if not (app / "default.metallib").is_file():
        raise ValueError("Missing compiled three-dimensional artwork.")
    if versions[0] != versions[1]:
        raise ValueError("App and extension disagree about version or deployment target.")
    for name in ["CikeReading.ttf", "OFL-NotoSerifSC.txt"]:
        if digest(app / name) != digest(ROOT / "App/Fonts" / name):
            raise ValueError("App font or license does not match the sources.")
    if not (app / "PlugIns/NowMindfulWidgets.appex/Metadata.appintents/extract.actionsdata").is_file():
        raise ValueError("Missing widget interaction metadata.")
    return versions[0]


def export_app(app, out):
    version, build, minimum = verify_bundle(app)
    count = len(json.loads((app / "practices.json").read_text()))
    with TemporaryDirectory(dir=out) as tmp:
        base = Path(tmp)
        shutil.copytree(app, base / "NowMindful.app")
        launcher = base / "在模拟器中打开.command"
        shutil.copy2(ROOT / "scripts/run-simulator.sh", launcher)
        launcher.chmod(0o755)
        subprocess.run(["bash", "-n", launcher], check=True)
        (base / "使用说明.md").write_text(f"""# 此刻正念 {version}（{build}）

在装有 Xcode 和 iOS 模拟器的 Apple 芯片 Mac 上，完整解压后双击「在模拟器中打开.command」。启动器会创建或复用「此刻正念 · 2.0 体验」模拟器，并安装这里的 App。需要 Xcode 命令行工具和支持 iPhone 16 Pro 的运行时。应用最低部署版本为 iOS {minimum}。

也可以把 NowMindful.app 拖到已启动的 iPhone 模拟器里。如果已有同标识的安装，它会被替换。真机需从源码另行签名安装。

## 试试看

- 把手指或鼠标放在花瓣上，往任意方向拖动。松手后角度保留。要换练习，点开始按钮右侧的换一换图标。
- 「练习」按十个日常场景分组。「吃饭」和「运动」可以直接点开，也可以搜「睡前呼吸」。共有 {count} 条练习。
- 第一次默认一分钟，花瓣依次落水。点时长可换流水、改时长或不限时。点「听引导」播放内置合成语音，更多选项可换声音。
- 「我的」能看日、周、月和时段热力图。点柱子或日期查看具体记录，点条目能再次打开。设置在右上角，可以试听声音和调整触感。
- 「回到正念」默认随打开 App 开启，系统可能询问是否允许实时活动。单次最长约 8 小时。可从「我的 → 设置」关闭。
- 长按主屏幕上的「此刻正念」图标，选小号或中号组件，轻点右下角换一句。这项操作与自动出现的锁屏入口彼此独立。
- 真机上可以在「设置 → 画面触感」里试「轻柔、适中、清晰」。呼吸节奏触感独立。模拟器可以体验画面与手势，无法还原手里的振动。
""")
        publish_archive(out / "此刻正念-模拟器.zip", base, files(base))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--output", type=Path, required=True)
    cli.add_argument("--source", action="store_true")
    cli.add_argument("--simulator", type=Path, help="Release-iphonesimulator/NowMindful.app")
    args = cli.parse_args()
    if not (args.source or args.simulator):
        cli.error("Choose --source or --simulator, or both.")
    out = args.output.resolve()
    if any(out == ROOT / directory or ROOT / directory in out.parents for directory in SOURCE_FOLDERS):
        cli.error("Choose a destination outside the source folders.")
    out.mkdir(exist_ok=True, parents=True)
    if args.source:
        export_source(out)
    if args.simulator:
        export_app(args.simulator.resolve(), out)
