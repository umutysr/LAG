#!/usr/bin/env python3
"""Capture eight real Android touchscreen unarmed attack directions in the QA scene."""
from __future__ import annotations
import argparse, csv, re, subprocess, time
from pathlib import Path
from run_android_qa import adb, capture, tap, wait_game

DIRECTIONS = ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
CENTERS = [49, 139, 227, 316, 402, 491, 579, 667]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--apk", type=Path, required=True)
    parser.add_argument("--out", type=Path, default=Path("REVIEW/stage_04_6"))
    parser.add_argument("--serial", default="emulator-5554")
    args = parser.parse_args()
    package = "com.umutyasar.lag.stage046qa"
    args.out.mkdir(parents=True, exist_ok=True)
    subprocess.run(["adb", "-s", args.serial, "install", "-r", str(args.apk)], check=True)
    adb(args.serial, "shell", "am", "force-stop", package)
    adb(args.serial, "shell", "am", "start", "-n", f"{package}/com.godot.game.GodotAppLauncher")
    wait_game(args.serial, package)
    time.sleep(18)
    sx = 1.0  # Emulator screenshot and input are both 720x1600.
    remote = "/sdcard/stage046_directions.mp4"
    rec = subprocess.Popen(["adb", "-s", args.serial, "shell", "screenrecord", "--bit-rate", "5000000", "--time-limit", "60", remote])
    rows = []
    for direction, x in zip(DIRECTIONS, CENTERS):
        adb(args.serial, "logcat", "-c")
        tap(args.serial, x, 238)
        time.sleep(0.12)
        log = adb(args.serial, "logcat", "-d", "-s", "godot:I", check=False)
        target = None
        for line in reversed(log.splitlines()):
            match = re.search(rf"QA_TARGET_SCREEN dir={direction} .*viewport=\(([-\d.]+),([-\d.]+)\) viewport_size=\(([-\d.]+),([-\d.]+)\)", line)
            if match:
                vx, vy, vw, vh = map(float, match.groups())
                target = (round(vx * 720 / vw), round(vy * 1600 / vh))
                break
        if target is None:
            rows.append([direction, "", "", "FAIL", "fixture did not report target position"])
            continue
        adb(args.serial, "logcat", "-c")
        tap(args.serial, *target)
        deadline = time.time() + 4.0
        observed = ""
        damage = []
        while time.time() < deadline:
            time.sleep(0.1)
            log = adb(args.serial, "logcat", "-d", "-s", "godot:I", check=False)
            traces = re.findall(r"STAGE45_TRACE anim=([^ ]+)", log)
            if traces and "attack_" in traces[-1]: observed = traces[-1]
            damage = re.findall(r"QA_DAMAGE enemy=F01_E001[^\n]*", log)
            if damage: break
        success = bool(damage) and "unarmed_attack_" in observed
        if success:
            image = capture(args.serial, args.out / f"direction_{direction}.png")
            rows.append([direction, observed, target, "PASS", damage[-1]])
        else:
            rows.append([direction, observed, target, "FAIL", "no matching attack clip/contact log"])
        tap(args.serial, 535, 320)  # QA-only fixture reset control.
        time.sleep(0.18)
    try:
        rec.wait(timeout=65)
    except subprocess.TimeoutExpired:
        rec.terminate()
    adb(args.serial, "pull", remote, str(args.out / "eight_direction_android.mp4"), check=False)
    with (args.out / "EIGHT_DIRECTION_ANDROID.csv").open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["direction", "observed_clip", "target_screen_xy", "result", "evidence"])
        writer.writerows(rows)
    return 0 if all(row[3] == "PASS" for row in rows) else 1


if __name__ == "__main__":
    raise SystemExit(main())
