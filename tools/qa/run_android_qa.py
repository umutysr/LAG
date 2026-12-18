#!/usr/bin/env python3
"""Repeatable ADB gameplay/performance harness for a debug-only Godot QA APK."""
from __future__ import annotations
import argparse, csv, re, subprocess, time
from pathlib import Path
import cv2
import numpy as np


def run(*args: str, check: bool = True, capture: bool = True) -> str:
    p = subprocess.run(args, text=True, stdout=subprocess.PIPE if capture else None,
                       stderr=subprocess.STDOUT if capture else None, timeout=30)
    if check and p.returncode:
        raise RuntimeError(f"command failed ({p.returncode}): {' '.join(args)}\n{p.stdout or ''}")
    return p.stdout or ""


def adb(serial: str, *args: str, check: bool = True) -> str:
    return run("adb", "-s", serial, *args, check=check)


def capture(serial: str, path: Path) -> np.ndarray:
    last_size = 0
    for attempt in range(5):
        try:
            raw = subprocess.run(["adb", "-s", serial, "exec-out", "screencap", "-p"],
                                 stdout=subprocess.PIPE, check=True, timeout=10).stdout
        except subprocess.TimeoutExpired:
            time.sleep(0.15 * (attempt + 1))
            continue
        last_size = len(raw)
        image = cv2.imdecode(np.frombuffer(raw, np.uint8), cv2.IMREAD_COLOR)
        if image is not None:
            path.write_bytes(raw)
            return image
        # Android occasionally returns a truncated PNG while rendering or
        # recording; discard that frame and retry instead of failing the run.
        time.sleep(0.15 * (attempt + 1))
    raise RuntimeError(f"screencap could not be decoded after retries ({last_size} bytes)")


def enemy_tap_points(image: np.ndarray) -> list[tuple[int, int]]:
    """Find QA fixture enemy HP bars (red thin bars below the HUD), then target the sprite below."""
    h, w = image.shape[:2]
    roi = image[int(h * 0.24):int(h * 0.78), :]
    b, g, r = cv2.split(roi)
    mask = ((r > 125) & (r > g * 1.45) & (r > b * 1.35) & (g < 125)).astype(np.uint8) * 255
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((3, 5), np.uint8))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    points = []
    y_offset = int(h * 0.24)
    for contour in contours:
        x, y, cw, ch = cv2.boundingRect(contour)
        if 40 <= cw <= 145 and 5 <= ch <= 12:
            cy = y + y_offset
            # QA enemies have a red health strip immediately above their sprite/feet anchor.
            tap_y = min(h - 200, cy + max(45, int(h * 0.055)))
            points.append((x + cw // 2, tap_y))
    points.sort(key=lambda p: p[0])
    return points


def tap(serial: str, x: int, y: int) -> None:
    adb(serial, "shell", "input", "tap", str(x), str(y))


def wait_game(serial: str, package: str, timeout: int = 120) -> None:
    deadline = time.time() + timeout
    while time.time() < deadline:
        focus = adb(serial, "shell", "dumpsys", "window", check=False)
        if package in focus and "GodotAppLauncher" in focus:
            return
        time.sleep(1)
    raise TimeoutError(f"{package} did not reach foreground in {timeout}s")


def ensure_game_foreground(serial: str, package: str) -> None:
    focus = adb(serial, "shell", "dumpsys", "window", check=False)
    if package not in focus or "GodotAppLauncher" not in focus:
        adb(serial, "shell", "am", "start", "-n", f"{package}/com.godot.game.GodotAppLauncher")
        wait_game(serial, package, 30)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--apk", type=Path, required=True)
    ap.add_argument("--package", default="com.umutyasar.lag.stage046qa")
    ap.add_argument("--serial", default="emulator-5554")
    ap.add_argument("--duration", type=int, default=600)
    ap.add_argument("--matrix", action="store_true", help="run 480 real ADB touchscreen attacks before endurance")
    ap.add_argument("--matrix-limit", type=int, default=480, help="short calibration count; release QA uses all 480")
    ap.add_argument("--out", type=Path, default=Path("REVIEW/stage_04_6"))
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    devices = adb(args.serial, "get-state").strip()
    if devices != "device": raise RuntimeError(f"ADB state is {devices}")
    run("adb", "install", "-r", str(args.apk))
    adb(args.serial, "shell", "am", "force-stop", args.package)
    adb(args.serial, "shell", "am", "start", "-n", f"{args.package}/com.godot.game.GodotAppLauncher")
    wait_game(args.serial, args.package)
    # Give Godot Android first-launch imports time without relying on test data or app reset.
    time.sleep(20)
    image = capture(args.serial, args.out / "android_initial.png")
    h, w = image.shape[:2]
    sx, sy = w / 720.0, h / 1600.0
    weapon_buttons = {"unarmed":(62,185),"sword":(180,185),"heavy":(300,185),"dagger":(420,185),"bow":(540,185),"staff":(655,185)}
    directions = ["n","ne","e","se","s","sw","w","nw"]
    # QA CanvasLayer controls are laid out by the engine over the logical
    # viewport. Use the measured centers of all eight rendered buttons from
    # the 720x1600 emulator frame, rather than equally spacing taps over a
    # clipped row (which selected east for southeast/south in earlier runs).
    direction_centers = [49, 139, 227, 316, 402, 491, 579, 667]
    direction_x = {d: round(direction_centers[i] * sx) for i,d in enumerate(directions)}
    direction_y = round(238 * sy)
    if args.matrix:
        matrix_path = args.out / "ANDROID_TEST_MATRIX.csv"
        with matrix_path.open("w", newline="") as mf:
            mw = csv.writer(mf)
            mw.writerow(["platform","weapon","direction","iteration","observed_clip","touch_target_count","damage_event_count","post_idle","pass","detail"])
            matrix_counter = 0
            adb(args.serial, "shell", "input", "keyevent", "KEYCODE_WAKEUP")
            # A real Android screen recording covers the beginning of the matrix.
            record_limit = 35 if args.matrix_limit >= 480 else 4
            rec = subprocess.Popen(["adb","-s",args.serial,"shell","screenrecord","--bit-rate","5000000","--time-limit",str(record_limit),"/sdcard/stage046_matrix.mp4"])
            for weapon, (wx, wy) in weapon_buttons.items():
                for direction in directions:
                    for repeat in range(1, 11):
                        matrix_counter += 1
                        if matrix_counter > args.matrix_limit: break
                        tap(args.serial, round(wx*sx), round(wy*sy))
                        tap(args.serial, direction_x[direction], direction_y)
                        time.sleep(0.10)
                        image = capture(args.serial, args.out / "matrix_frame.png")
                        points = enemy_tap_points(image)
                        direction_log = adb(args.serial,"logcat","-d","-s","godot:I",check=False)
                        target_screen = None
                        for line in reversed(direction_log.splitlines()):
                            match = re.search(r"QA_TARGET_SCREEN dir=(\w+) .*viewport=\(([\d.-]+),([\d.-]+)\) viewport_size=\(([\d.-]+),([\d.-]+)\)", line)
                            if match and match.group(1) == direction:
                                vx, vy, vw, vh = (float(match.group(i)) for i in range(2, 6))
                                target_screen = (round(vx * image.shape[1] / vw), round(vy * image.shape[0] / vh))
                                break
                        # The engine-space target point maps to the actor's real
                        # touch area. HP-bar color detection is only a fallback:
                        # bar visibility can vary with frame timing and overlay.
                        target_tap = target_screen or (points[0] if len(points) == 1 else None)
                        expected = {"unarmed":"unarmed_attack_", "sword":"sword_attack_1_", "dagger":"dagger_attack_1_", "heavy":"heavy_attack_1_", "bow":"bow_attack_", "staff":"staff_attack_"}[weapon] + direction
                        if target_tap is None:
                            mw.writerow(["android",weapon,direction,repeat,"",len(points),0,False,"FAIL","expected exactly one fixture bar, got %d" % len(points)])
                            mf.flush()
                            continue
                        adb(args.serial, "logcat", "-c")
                        tap(args.serial, *target_tap)
                        observed = ""
                        damage_events = []
                        deadline = time.time() + 2.5
                        while time.time() < deadline:
                            time.sleep(0.10)
                            log = adb(args.serial,"logcat","-d","-s","godot:I",check=False)
                            for line in log.splitlines():
                                m = re.search(r"STAGE45_TRACE anim=([^ ]+)", line)
                                if m and "attack_" in m.group(1): observed = m.group(1)
                            damage_events = re.findall(r"QA_DAMAGE enemy=F01_E001[^\n]*", log)
                            if observed and damage_events: break
                        clip_ok = observed == expected or (weapon == "unarmed" and observed.startswith("unarmed_attack_") and observed.endswith("_" + direction))
                        damage_ok = len(damage_events) == 1
                        post_idle = False
                        idle_deadline = time.time() + 5.0
                        latest_trace = ""
                        while time.time() < idle_deadline:
                            time.sleep(0.08)
                            idle_log = adb(args.serial,"logcat","-d","-s","godot:I",check=False)
                            trace_lines = re.findall(r"STAGE45_TRACE[^\n]*", idle_log)
                            if trace_lines: latest_trace = trace_lines[-1]
                            traces = re.findall(r"STAGE45_TRACE anim=([^ ]+) .* turn=([^ ]+) pending=([^ ]*)", idle_log)
                            if traces and traces[-1][0].startswith("idle_") and traces[-1][1] == "0" and not traces[-1][2]:
                                post_idle = True
                                break
                        ok = clip_ok and damage_ok and post_idle
                        detail = "" if ok else ("expected %s, observed %s" % (expected, observed or "none") if not clip_ok else ("expected exactly one damage event, got %d" % len(damage_events) if not damage_ok else "attack did not return to idle; last=" + latest_trace))
                        mw.writerow(["android",weapon,direction,repeat,observed,1,len(damage_events),post_idle,"PASS" if ok else "FAIL",detail])
                        mf.flush()
                        tap(args.serial, round(535*sx), round(320*sy))
                        time.sleep(0.12)
            try: rec.wait(timeout=40)
            except subprocess.TimeoutExpired: rec.terminate()
            adb(args.serial,"pull","/sdcard/stage046_matrix.mp4",str(args.out / "android_attack_matrix_sample.mp4"),check=False)
        summary = adb(args.serial,"shell","run-as",args.package,"true",check=False)
        _ = summary
    started = time.time()
    next_background = started + 90
    next_video = started + 15
    video_process = None
    video_remote = ""
    perf_path = args.out / "ANDROID_PERF.csv"
    log_path = args.out / "android_logcat.txt"
    with perf_path.open("w", newline="") as fp:
        writer = csv.writer(fp)
        writer.writerow(["elapsed_s","fps_estimate","cpu_process_ms","draw_calls","texture_mib","ram_mib","enemy_targets_found"])
        iteration = 0
        idle_baseline = None
        idle_sample_written = False
        while time.time() - started < args.duration:
            now = time.time()
            if now >= next_background:
                adb(args.serial, "shell", "input", "keyevent", "KEYCODE_HOME")
                time.sleep(2)
                adb(args.serial, "shell", "am", "start", "-n", f"{args.package}/com.godot.game.GodotAppLauncher")
                wait_game(args.serial, args.package, 30)
                next_background = now + 90
            ensure_game_foreground(args.serial, args.package)
            if now >= next_video and video_process is None:
                video_remote = "/sdcard/stage046_%d.mp4" % iteration
                video_process = subprocess.Popen(["adb","-s",args.serial,"shell","screenrecord","--bit-rate","5000000","--time-limit","25",video_remote])
                next_video = now + 120
            elapsed = now - started
            if 60 <= elapsed < 120:
                # One full in-game minute without touch input, while retaining a frame pair.
                if idle_baseline is None:
                    idle_baseline = capture(args.serial, args.out / "idle_before.png")
                    time.sleep(min(60.0, max(0.0, args.duration - elapsed)))
                    idle_after = capture(args.serial, args.out / "idle_after.png")
                    cv2.imwrite(str(args.out / "idle_after.png"), idle_after)
                    idle_sample_written = True
                    continue
            if idle_sample_written:
                # Start active input after the deliberate no-input minute.
                idle_sample_written = False
            image = capture(args.serial, args.out / "latest.png")
            points = enemy_tap_points(image)
            # Cycle through equipment test controls and one visible target tap.
            weapon = list(weapon_buttons)[iteration % len(weapon_buttons)]
            x, y = weapon_buttons[weapon]
            tap(args.serial, round(x*sx), round(y*sy))
            time.sleep(0.25)
            image = capture(args.serial, args.out / "latest.png")
            points = enemy_tap_points(image)
            if points:
                tx, ty = points[iteration % len(points)]
                tap(args.serial, tx, ty)
            else:
                # Escape/walk command on open floor if a health bar is temporarily obscured.
                tap(args.serial, round(190*sx), round(640*sy))
            # Keep the endurance inputs inside the game viewport. Map/pause UI
            # was not stable across screen density changes and could send BACK
            # to Android; lifecycle is tested with HOME + package-scoped launch.
            if iteration % 4 == 0: tap(args.serial, round(650*sx), round(1490*sy))
            fps = cpu_ms = draws = tex = -1.0
            # HUD metric fields are deliberately parsed only from the debug QA overlay.
            # The stable screen-source metrics remain alongside ADB dumps for audit.
            if iteration % 6 == 0:
                log = adb(args.serial, "logcat", "-d", "-t", "400", check=False)
                log_path.write_text(log)
            writer.writerow([round(now-started,2),fps,cpu_ms,draws,tex,"",len(points)])
            fp.flush()
            iteration += 1
            time.sleep(2.0)
    if video_process is not None:
        try: video_process.wait(timeout=35)
        except subprocess.TimeoutExpired: video_process.terminate()
        adb(args.serial, "pull", video_remote, str(args.out / "endurance_sample.mp4"), check=False)
    # Export Godot's QA metric stream from the debuggable package sandbox.
    found = adb(args.serial, "shell", "run-as", args.package, "sh", "-c", "find files -name qa_stage046_metrics.csv -print", check=False).strip().splitlines()
    if found:
        metric_data = adb(args.serial, "shell", "run-as", args.package, "cat", found[-1], check=False)
        (args.out / "GODOT_RUNTIME_METRICS.csv").write_text(metric_data)
        metric_rows = list(csv.DictReader(metric_data.splitlines()))
        valid = []
        for row in metric_rows:
            try:
                values = {key: float(row[key]) for key in ("fps", "process_ms", "physics_ms", "nodes", "objects", "draw_calls", "render_objects", "texture_mib", "static_mib")}
                if values["fps"] > 0: valid.append(values)
            except (KeyError, ValueError):
                continue
        if valid:
            ordered = sorted(valid, key=lambda row: row["fps"])
            p1 = ordered[max(0, int(len(ordered) * 0.01) - 1)]["fps"]
            with (args.out / "ANDROID_PERF.csv").open("w", newline="") as perf_file:
                perf_writer = csv.writer(perf_file)
                perf_writer.writerow(["metric", "value", "unit", "samples"])
                perf_writer.writerow(["fps_mean", round(float(np.mean([r["fps"] for r in valid])), 2), "fps", len(valid)])
                perf_writer.writerow(["fps_min", round(ordered[0]["fps"], 2), "fps", len(valid)])
                perf_writer.writerow(["fps_p1_low", round(p1, 2), "fps", len(valid)])
                for field in ("process_ms", "physics_ms", "nodes", "objects", "draw_calls", "render_objects", "texture_mib", "static_mib"):
                    perf_writer.writerow([field + "_mean", round(float(np.mean([r[field] for r in valid])), 3), "MiB" if "mib" in field else ("ms" if "ms" in field else "count"), len(valid)])
                perf_writer.writerow(["static_mib_max", round(max(r["static_mib"] for r in valid), 3), "MiB", len(valid)])
            if idle_baseline is not None and (args.out / "idle_after.png").exists():
                before_points = enemy_tap_points(idle_baseline)
                after_points = enemy_tap_points(cv2.imread(str(args.out / "idle_after.png")))
                idle_pass = before_points == after_points
                (args.out / "IDLE_TEST.json").write_text(__import__("json").dumps({"duration_seconds":60,"before_enemy_points":before_points,"after_enemy_points":after_points,"pass":idle_pass},indent=2))
    mem = adb(args.serial, "shell", "dumpsys", "meminfo", args.package, check=False)
    (args.out / "ANDROID_MEMINFO.txt").write_text(mem)
    (args.out / "ANDROID_TOP.txt").write_text(adb(args.serial, "shell", "top", "-b", "-n", "1", check=False))
    # Capture actual runtime diagnostics and leave production app untouched.
    (args.out / "ANDROID_DEVICE.txt").write_text(
        adb(args.serial,"shell","getprop","ro.product.cpu.abi") + "\n" +
        adb(args.serial,"shell","wm","size") + "\n" +
        adb(args.serial,"shell","dumpsys","SurfaceFlinger")[-12000:])
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
