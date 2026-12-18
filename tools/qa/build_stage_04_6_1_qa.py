#!/usr/bin/env python3
"""Build an isolated Android QA package without changing the owner's project settings."""
from __future__ import annotations
import argparse
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, default=Path("/tmp/LAG_04_6_1_QA.apk"))
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    project_path = GAME / "project.godot"
    preset_path = GAME / "export_presets.cfg"
    project_original = project_path.read_bytes()
    preset_original = preset_path.read_bytes()
    project = project_original.decode("utf-8")
    preset = preset_original.decode("utf-8")
    project, project_count = re.subn(r'(?m)^run/main_scene="[^"]+"$', 'run/main_scene="res://tests/stage_04_6_android_qa.tscn"', project, count=1)
    preset, preset_count = re.subn(r'(?m)^package/unique_name="[^"]+"$', 'package/unique_name="com.umutyasar.lag.stage046qa"', preset, count=1)
    preset, permission_count = re.subn(r'(?m)^permissions/internet=false$', 'permissions/internet=true', preset, count=1)
    if project_count != 1 or preset_count != 1 or permission_count != 1:
        raise RuntimeError("QA export settings were not found exactly once; files left unchanged")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    try:
        project_path.write_text(project)
        preset_path.write_text(preset)
        subprocess.run([args.godot, "--headless", "--path", str(GAME), "--export-debug", "Android Debug", str(args.output.resolve())], check=True)
    finally:
        project_path.write_bytes(project_original)
        preset_path.write_bytes(preset_original)
    print(args.output.resolve())
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
