#!/usr/bin/env python3
"""Export an isolated Android QA package using the real production main scene."""
from __future__ import annotations
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"


def main() -> int:
    project_path = GAME / "project.godot"
    preset_path = GAME / "export_presets.cfg"
    project_original, preset_original = project_path.read_bytes(), preset_path.read_bytes()
    project, preset = project_original.decode(), preset_original.decode()
    project, a = re.subn(r'(?m)^run/main_scene="[^"]+"$', 'run/main_scene="res://tests/stage_04_6_android_qa.tscn"', project, count=1)
    preset, b = re.subn(r'(?m)^package/unique_name="[^"]+"$', 'package/unique_name="com.umutyasar.lag.stage05qa"', preset, count=1)
    preset, c = re.subn(r'(?m)^permissions/internet=false$', 'permissions/internet=true', preset, count=1)
    if (a,b,c) != (1,1,1): raise RuntimeError("Could not isolate QA export settings")
    output = ROOT / "game/builds/android/LAG_05_QA.apk"
    output.parent.mkdir(parents=True,exist_ok=True)
    try:
        project_path.write_text(project)
        preset_path.write_text(preset)
        subprocess.run(["godot","--headless","--path",str(GAME),"--export-debug","Android Debug",str(output)],check=True)
    finally:
        project_path.write_bytes(project_original)
        preset_path.write_bytes(preset_original)
    print(output)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
