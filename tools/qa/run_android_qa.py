#!/usr/bin/env python3
"""Repeatable ADB gameplay/performance harness for a debug-only Godot QA APK."""
from __future__ import annotations
import argparse, csv, json, math, re, socket, subprocess, time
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



MOVEMENT_SCENARIOS = [
    "attack_during_escape", "escape_during_approach", "switch_enemy_target",
    "escape_between_three_enemies", "rapid_successive_taps", "enemy_occupies_destination",
    "enemy_dies_during_approach", "select_enemy_through_wall", "walk_to_attack_transition",
    "attack_to_walk_transition", "corridor_retreat", "ranged_attack_then_retreat",
    "enemy_near_item_selection", "cancel_automatic_walk",
]


def qa_rpc(serial: str, request: dict, timeout: float = 8.0) -> dict:
    payload = (json.dumps(request, separators=(",", ":")) + "\n").encode()
    last_error = None
    for _ in range(4):
        try:
            with socket.create_connection(("127.0.0.1", 27841), timeout=timeout) as client:
                client.settimeout(timeout)
                client.sendall(payload)
                data = bytearray()
                while b"\n" not in data:
                    chunk = client.recv(65536)
                    if not chunk: break
                    data.extend(chunk)
                if not data: raise RuntimeError("QA control returned no response")
                return json.loads(bytes(data).split(b"\n", 1)[0])
        except (OSError, RuntimeError, json.JSONDecodeError) as exc:
            last_error = exc
            time.sleep(0.08)
    raise RuntimeError(f"QA control RPC failed: {last_error}")


def android_tap_projected(serial: str, point: dict, viewport: tuple[float, float], device: tuple[int, int]) -> dict:
    vx, vy = viewport
    width, height = device
    x = round(float(point["x"]) * width / vx)
    y = round(float(point["y"]) * height / vy)
    adb(serial, "shell", "input", "tap", str(x), str(y))
    return {"x": x, "y": y, "kind": "android_input_tap"}


def wait_qa_settled(serial: str, timeout: float = 5.0) -> dict:
    deadline = time.time() + timeout
    latest = {}
    while time.time() < deadline:
        latest = qa_rpc(serial, {"command": "status"})
        if str(latest.get("turn_state")) in ("0", "WAITING_FOR_PLAYER") and not latest.get("attack_active") and not latest.get("nav_active") and not latest.get("auto_walk") and not latest.get("pending_kind"):
            return latest
        time.sleep(0.07)
    return latest


def scenario_actions(name: str, fixture: dict, serial: str, device: tuple[int, int]) -> list[dict]:
    viewport = (float(fixture["viewport_w"]), float(fixture["viewport_h"]))
    world_keys = {
        "project_a": "a", "project_b": "b", "project_escape": "escape_world",
        "project_opposite": "opposite_world", "project_walk": "walk_world",
        "project_corridor": "corridor_world", "project_rapid_first": "rapid_first_world",
        "project_rapid_last": "rapid_last_world",
    }
    def touch(key: str) -> dict:
        world = fixture[world_keys[key]]
        projected = qa_rpc(serial, {"command":"project", "x":world[0], "y":world[1]})
        return android_tap_projected(serial, projected, viewport, device)
    actions: list[dict] = []
    if name == "attack_during_escape":
        actions.append(touch("project_a")); time.sleep(0.035); actions.append(touch("project_escape"))
    elif name == "escape_during_approach":
        actions.append(touch("project_a")); time.sleep(0.025); actions.append(touch("project_opposite"))
    elif name == "switch_enemy_target":
        actions.append(touch("project_a")); time.sleep(0.025); actions.append(touch("project_b"))
    elif name == "escape_between_three_enemies": actions.append(touch("project_escape"))
    elif name == "rapid_successive_taps":
        actions.append(touch("project_rapid_first")); time.sleep(0.025); actions.append(touch("project_rapid_last"))
    elif name == "enemy_occupies_destination":
        actions.append(touch("project_a")); time.sleep(0.02); actions.append(touch("project_rapid_last"))
        cell = [round(v) for v in fixture["rapid_last_cell"]]
        qa_rpc(serial, {"command": "occupy", "cell_x": cell[0], "cell_y": cell[1]})
    elif name == "enemy_dies_during_approach":
        actions.append(touch("project_a")); time.sleep(0.025); qa_rpc(serial, {"command": "kill_a"})
    elif name == "select_enemy_through_wall": actions.append(touch("project_a"))
    elif name == "walk_to_attack_transition":
        actions.append(touch("project_walk")); time.sleep(0.15); actions.append(touch("project_a"))
    elif name == "attack_to_walk_transition":
        actions.append(touch("project_a")); time.sleep(0.03); actions.append(touch("project_escape"))
    elif name == "corridor_retreat": actions.append(touch("project_escape"))
    elif name == "ranged_attack_then_retreat":
        actions.append(touch("project_a")); time.sleep(0.10); actions.append(touch("project_escape"))
    elif name == "enemy_near_item_selection":
        qa_rpc(serial, {"command": "place_item"}); actions.append(touch("project_a"))
    elif name == "cancel_automatic_walk":
        actions.append(touch("project_walk")); time.sleep(0.025); actions.append(touch("project_opposite"))
    return actions


def evaluate_movement_scenario(name: str, fixture: dict, before: dict, after: dict) -> tuple[bool, str]:
    start = fixture["origin"]
    pos = after.get("position", start)
    moved = math.dist(start, pos) > 12.0
    enemies = {e["id"]: e for e in after.get("enemies", [])}
    a_before = next((e for e in before.get("enemies", []) if e["id"] == fixture["target_a"]), {})
    a_after = enemies.get(fixture["target_a"], {})
    b_before = next((e for e in before.get("enemies", []) if e["id"] == fixture["target_b"]), {})
    b_after = enemies.get(fixture["target_b"], {})
    a_hit = bool(a_before and a_after and a_after.get("hp", 1e9) < a_before.get("hp", 1e9))
    b_hit = bool(b_before and b_after and b_after.get("hp", 1e9) < b_before.get("hp", 1e9))
    tap_history = after.get("touch_history", [])
    a_tapped = any(event.get("id") == fixture["target_a"] for event in tap_history)
    b_tapped = any(event.get("id") == fixture["target_b"] for event in tap_history)
    stable = str(after.get("turn_state")) in ("0", "WAITING_FOR_PLAYER") and not after.get("attack_active") and not after.get("nav_active") and not after.get("auto_walk") and not after.get("pending_kind")
    no_overlap = all(tuple(after.get("cell", [])) != tuple(e.get("cell", [])) for e in after.get("enemies", []) if e.get("alive"))
    target_clear = not after.get("target_id") and not after.get("attack_target")
    checks: dict[str, tuple[bool, str]] = {
        "attack_during_escape": (a_tapped and moved and a_hit and target_clear and no_overlap, f"A_tapped={a_tapped}; moved={moved}; target_hit_once={a_hit}; target_clear={target_clear}"),
        "escape_during_approach": (moved and not a_hit and target_clear, f"moved={moved}; unexpected_attack={a_hit}; target_clear={target_clear}"),
        "switch_enemy_target": (a_tapped and b_tapped and a_hit and b_hit and after.get("target_id") == fixture["target_b"], f"A_tapped={a_tapped}; B_tapped={b_tapped}; A_hit={a_hit}; B_hit={b_hit}; selected={after.get('target_id')}"),
        "escape_between_three_enemies": (moved and target_clear and no_overlap, f"moved={moved}; target_clear={target_clear}; no_overlap={no_overlap}"),
        "rapid_successive_taps": (moved and target_clear and no_overlap, f"moved={moved}; final_cell={after.get('cell')}; no_overlap={no_overlap}"),
        "enemy_occupies_destination": (a_hit and not b_hit and no_overlap and target_clear, f"initial_A_hit={a_hit}; occupied_B_hit={b_hit}; no_overlap={no_overlap}; target_clear={target_clear}"),
        "enemy_dies_during_approach": (a_tapped and (not a_after.get("alive", True) if a_after else True) and not after.get("attack_active") and not after.get("nav_active") and after.get("target_id") != fixture["target_a"], f"A_tapped={a_tapped}; target_removed_or_dead={not a_after.get('alive', True) if a_after else True}; nav={after.get('nav_active')}; target={after.get('target_id')}"),
        "select_enemy_through_wall": (not fixture["los_a"] and not a_hit and after.get("target_id") != fixture["target_a"], f"LOS={fixture['los_a']}; target_hit={a_hit}; selected={after.get('target_id')}"),
        "walk_to_attack_transition": (a_hit and stable and str(after.get("animation", "")).startswith("idle_"), f"target_hit={a_hit}; stable={stable}; animation={after.get('animation')}"),
        "attack_to_walk_transition": (a_hit and moved and target_clear and no_overlap, f"target_hit={a_hit}; moved={moved}; target_clear={target_clear}"),
        "corridor_retreat": (moved and target_clear and no_overlap, f"moved={moved}; target_clear={target_clear}; no_overlap={no_overlap}"),
        "ranged_attack_then_retreat": (a_tapped and a_hit and moved and target_clear and fixture.get("weapon") == "bow", f"bow={fixture.get('weapon')}; A_tapped={a_tapped}; target_hit={a_hit}; retreat={moved}"),
        "enemy_near_item_selection": (a_tapped and a_hit and not after.get("pending_kind") and after.get("target_id") == fixture["target_a"], f"A_tapped={a_tapped}; enemy_hit={a_hit}; selected={after.get('target_id')}"),
        "cancel_automatic_walk": (moved and target_clear and no_overlap, f"moved={moved}; final={after.get('cell')}; target_clear={target_clear}"),
    }
    return checks[name]


def run_movement_matrix(args: argparse.Namespace, device: tuple[int, int]) -> None:
    serial = args.serial
    scenario_names = [value.strip() for value in args.movement_scenarios.split(",") if value.strip()] if args.movement_scenarios else MOVEMENT_SCENARIOS
    out = args.out
    out.mkdir(parents=True, exist_ok=True)
    adb(serial, "forward", "tcp:27841", "tcp:27841")
    ready_deadline = time.time() + 60
    while True:
        try:
            qa_rpc(serial, {"command": "status"}, timeout=1.0)
            break
        except Exception:
            if time.time() >= ready_deadline: raise
            time.sleep(0.25)
    # Preserve evidence from the actual Android game, separately from QA setup and RPC.
    first = capture(serial, out / "gameplay_start.png")
    matrix_path = out / "MOVEMENT_MATRIX.csv"
    preserved_passes: list[dict[str, str]] = []
    if args.resume and matrix_path.exists():
        with matrix_path.open(newline="") as previous:
            preserved_passes = [row for row in csv.DictReader(previous) if row.get("result") == "PASS"]
    completed = {(row.get("scenario", ""), int(row.get("iteration", "0"))) for row in preserved_passes}
    metrics_path = out / "GODOT_RUNTIME_METRICS.csv"
    metrics_path.write_text("")

    def collect_runtime_metrics() -> None:
        # Godot user:// maps directly to the app's files directory. Avoid a
        # recursive find here: older lifecycle-test CSVs can otherwise be
        # selected accidentally and masquerade as frame-time telemetry.
        current = adb(serial, "exec-out", "run-as", args.package, "cat", "files/qa_stage046_metrics.csv", check=False)
        if not current.strip(): return
        previous = metrics_path.read_text() if metrics_path.exists() else ""
        lines = current.splitlines()
        metrics_path.write_text((previous + "\n" if previous else "") + "\n".join(lines if not previous else lines[1:]) + "\n")

    def restart_qa_app() -> None:
        collect_runtime_metrics()
        adb(serial, "shell", "am", "force-stop", args.package)
        adb(serial, "shell", "am", "start", "-n", f"{args.package}/com.godot.game.GodotAppLauncher")
        wait_game(serial, args.package, 30)
        deadline = time.time() + 45
        while time.time() < deadline:
            try:
                qa_rpc(serial, {"command": "status"}, timeout=2.0)
                return
            except Exception:
                time.sleep(0.25)
        raise RuntimeError("QA RPC did not return after controlled Android restart")
    with matrix_path.open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["scenario", "iteration", "origin_x", "origin_y", "fixture_json", "touches_json", "expected", "actual_position", "actual_cell", "target_id", "animation", "turn_number", "turn_state", "pending_kind", "nav_active", "auto_walk", "attack_active", "player_target_hp_delta", "target_a_alive", "target_b_hp_delta", "idle_after", "no_overlap", "result", "detail", "state_json"])
        for row in preserved_passes: writer.writerow([row.get(key, "") for key in ["scenario", "iteration", "origin_x", "origin_y", "fixture_json", "touches_json", "expected", "actual_position", "actual_cell", "target_id", "animation", "turn_number", "turn_state", "pending_kind", "nav_active", "auto_walk", "attack_active", "player_target_hp_delta", "target_a_alive", "target_b_hp_delta", "idle_after", "no_overlap", "result", "detail", "state_json"]])
        failures: list[dict] = []
        done = len(preserved_passes)
        gameplay_recording = None
        gameplay_recording_remote = ""
        # Interleave scenarios by repeat to capture broad first-pass gameplay evidence.
        for iteration in range(args.movement_start_index, args.movement_start_index + args.movement_repeats):
            for index, name in enumerate(scenario_names[:args.movement_scenario_limit]):
                if (name, iteration + 1) in completed: continue
                if not args.resume and iteration == 0 and index in (0, 7):
                    gameplay_recording_remote = f"/sdcard/stage0461_movement_{index + 1:02d}.mp4"
                    gameplay_recording = subprocess.Popen(["adb", "-s", serial, "shell", "screenrecord", "--bit-rate", "3500000", "--time-limit", "60", gameplay_recording_remote])
                fixture = qa_rpc(serial, {"command": "prepare", "scenario": name, "iteration": iteration})
                if not fixture.get("ok"):
                    detail = fixture.get("error", "fixture setup failed")
                    writer.writerow([name, iteration + 1, "", "", json.dumps(fixture), "[]", "fixture must provide three reachable enemies", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "BLOCKED", detail, json.dumps(fixture)])
                    file.flush(); failures.append({"scenario":name,"iteration":iteration+1,"status":"BLOCKED","detail":detail}); done += 1
                    if iteration == 0 and index in (6, 13) and gameplay_recording is not None:
                        try: gameplay_recording.wait(timeout=8)
                        except subprocess.TimeoutExpired: gameplay_recording.terminate()
                        video_path = out / f"gameplay_movement_{'01_07' if index == 6 else '08_14'}.mp4"
                        adb(serial, "pull", gameplay_recording_remote, str(video_path), check=False)
                        gameplay_recording = None
                    continue
                before = qa_rpc(serial, {"command": "status"})
                qa_rpc(serial, {"command": "event", "name": f"gameplay:{name}:{iteration+1}"})
                actions = scenario_actions(name, fixture, serial, device)
                # Three real Android screen recordings document one pass through the complete matrix.
                # Recording is opt-in only around the first repeat to cap the artifact size.
                actual_touches = actions
                deadline = time.time() + (8.0 if name in ["walk_to_attack_transition", "escape_during_approach"] else 5.0)
                after = qa_rpc(serial, {"command": "status"})
                while time.time() < deadline:
                    if str(after.get("turn_state")) in ("0", "WAITING_FOR_PLAYER") and not after.get("attack_active") and not after.get("nav_active") and not after.get("pending_kind"):
                        break
                    time.sleep(0.08); after = qa_rpc(serial, {"command": "status"})
                # A final state sample after a short idle interval catches late re-attacks or walk overrides.
                time.sleep(0.28)
                after = qa_rpc(serial, {"command": "status"})
                passed, detail = evaluate_movement_scenario(name, fixture, before, after)
                if not after.get("animation", "").startswith("idle_") and not after.get("attack_active") and not after.get("nav_active"):
                    detail += f"; idle_clip={after.get('animation')}"
                    passed = False
                a_before = next((e for e in before.get("enemies", []) if e["id"] == fixture["target_a"]), {})
                a_after = next((e for e in after.get("enemies", []) if e["id"] == fixture["target_a"]), {})
                b_before = next((e for e in before.get("enemies", []) if e["id"] == fixture["target_b"]), {})
                b_after = next((e for e in after.get("enemies", []) if e["id"] == fixture["target_b"]), {})
                result = "PASS" if passed else "FAIL"
                record = {"scenario":name,"iteration":iteration+1,"initial":before,"expected":detail,"actual":after,"touches":actual_touches,"result":result}
                writer.writerow([name, iteration+1, *fixture["origin"], json.dumps(fixture, separators=(",", ":")), json.dumps(actual_touches), detail, json.dumps(after.get("position")), json.dumps(after.get("cell")), after.get("target_id"), after.get("animation"), after.get("turn_number"), after.get("turn_state"), after.get("pending_kind"), after.get("nav_active"), after.get("auto_walk"), after.get("attack_active"), round(float(a_before.get("hp",0))-float(a_after.get("hp",0)),2) if a_after else "dead", a_after.get("alive",False), round(float(b_before.get("hp",0))-float(b_after.get("hp",0)),2) if b_after else "dead", str(after.get("animation","")).startswith("idle_"), all(tuple(after.get("cell",[])) != tuple(e.get("cell",[])) for e in after.get("enemies",[]) if e.get("alive")), result, detail, json.dumps(record, separators=(",", ":"))])
                file.flush(); done += 1
                if not passed: failures.append(record)
                if iteration == 0 and index in (0, 5, 10): capture(serial, out / f"movement_sample_{index+1:02d}.png")
                if iteration == 0 and index in (6, 13) and gameplay_recording is not None:
                    try: gameplay_recording.wait(timeout=8)
                    except subprocess.TimeoutExpired: gameplay_recording.terminate()
                    video_path = out / f"gameplay_movement_{'01_07' if index == 6 else '08_14'}.mp4"
                    adb(serial, "pull", gameplay_recording_remote, str(video_path), check=False)
                    gameplay_recording = None
                if done % 20 == 0: print(f"Android movement QA: {done}/{args.movement_repeats*min(len(scenario_names),args.movement_scenario_limit)}")
                if args.restart_every > 0 and done % args.restart_every == 0 and done < args.movement_repeats * min(len(scenario_names),args.movement_scenario_limit):
                    restart_qa_app()
        collect_runtime_metrics()
    log = adb(serial, "logcat", "-d", "-s", "godot:I", check=False)
    (out / "ANDROID_GAMEPLAY_LOGCAT.txt").write_text(log)
    # Keep only events from this run and report isolated low-FPS events with their marker.
    import shutil
    source = out / "GODOT_RUNTIME_METRICS.csv"
    if source.exists():
        rows = list(csv.DictReader(source.read_text().splitlines()))
        lows = [row for row in rows if row.get("fps") and float(row["fps"]) <= 5]
        with (out / "PERFORMANCE_SPIKES.csv").open("w", newline="") as f:
            w = csv.writer(f); w.writerow(["elapsed_s","fps","process_ms","draw_calls","texture_mib","static_mib","event","event_elapsed_ms"])
            for row in lows: w.writerow([row.get(k,"") for k in ["elapsed_s","fps","process_ms","draw_calls","texture_mib","static_mib","event","event_elapsed_ms"]])
    requested = args.movement_repeats * min(len(scenario_names), args.movement_scenario_limit)
    (out / "MOVEMENT_SUMMARY.json").write_text(json.dumps({"requested":requested,"executed":done,"pass":done-len(failures),"fail_or_blocked":len(failures),"failures":failures},indent=2))
    if failures:
        print(f"Movement matrix: {done-len(failures)}/{done} passed; failures: {len(failures)}")
    else:
        print(f"Movement matrix: {done}/{done} passed")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--apk", type=Path, required=True)
    ap.add_argument("--package", default="com.umutyasar.lag.stage046qa")
    ap.add_argument("--serial", default="emulator-5554")
    ap.add_argument("--duration", type=int, default=600)
    ap.add_argument("--background-interval", type=int, default=90, help="seconds between lifecycle background/foreground cycles; set 0 for uninterrupted performance runs")
    ap.add_argument("--matrix", action="store_true", help="run 480 real ADB touchscreen attacks before endurance")
    ap.add_argument("--matrix-limit", type=int, default=480, help="short calibration count; release QA uses all 480")
    ap.add_argument("--out", type=Path, default=Path("REVIEW/stage_04_6"))
    ap.add_argument("--movement-matrix", action="store_true", help="run 14 × repeated Android touch/escape scenarios")
    ap.add_argument("--movement-repeats", type=int, default=20)
    ap.add_argument("--movement-start-index", type=int, default=0, help="zero-based repeat index, useful for deterministic extra fixture positions")
    ap.add_argument("--movement-scenario-limit", type=int, default=14)
    ap.add_argument("--movement-scenarios", default="", help="optional comma-separated movement scenario selection")
    ap.add_argument("--resume", action="store_true", help="keep previous PASS rows and execute only missing or failed movement cases")
    ap.add_argument("--restart-every", type=int, default=20, help="restart the QA app after this many cases to bound emulator/GLES lifetime issues")
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    devices = adb(args.serial, "get-state").strip().splitlines()[-1]
    if devices != "device": raise RuntimeError(f"ADB state is {devices}")
    run("adb", "install", "-r", str(args.apk))
    adb(args.serial, "shell", "am", "force-stop", args.package)
    adb(args.serial, "shell", "am", "start", "-n", f"{args.package}/com.godot.game.GodotAppLauncher")
    wait_game(args.serial, args.package)
    # Give Godot Android first-launch imports time without relying on test data or app reset.
    time.sleep(20)
    image = capture(args.serial, args.out / "android_initial.png")
    h, w = image.shape[:2]
    if args.movement_matrix:
        run_movement_matrix(args, (w, h))
        return 0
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
    next_background = started + args.background_interval if args.background_interval > 0 else float("inf")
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
            if args.background_interval > 0 and now >= next_background:
                adb(args.serial, "shell", "input", "keyevent", "KEYCODE_HOME")
                time.sleep(2)
                adb(args.serial, "shell", "am", "start", "-n", f"{args.package}/com.godot.game.GodotAppLauncher")
                wait_game(args.serial, args.package, 30)
                next_background = now + args.background_interval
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
    # Read fixed user:// paths; recursive find can accidentally select saves or stale test files.
    metric_data = adb(args.serial, "exec-out", "run-as", args.package, "cat", "files/qa_stage046_metrics.csv", check=False)
    if metric_data.startswith("elapsed_s,fps,"):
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
    frame_data = adb(args.serial, "exec-out", "run-as", args.package, "cat", "files/qa_stage048_frame_times.csv", check=False)
    if frame_data.startswith("elapsed_s,frame_time_ms,"):
        frame_path = args.out / "GODOT_FRAME_TIMES.csv"
        frame_path.write_text(frame_data)
        frame_rows = list(csv.DictReader(frame_data.splitlines()))
        frame_ms = []
        for row in frame_rows:
            try:
                value = float(row["frame_time_ms"])
                if 0.0 < value < 1000.0: frame_ms.append(value)
            except (KeyError, ValueError):
                continue
        if frame_ms:
            with (args.out / "ANDROID_PERF.csv").open("a", newline="") as perf_file:
                perf_writer = csv.writer(perf_file)
                perf_writer.writerow(["frame_time_mean", round(float(np.mean(frame_ms)), 4), "ms", len(frame_ms)])
                perf_writer.writerow(["frame_time_p95", round(float(np.percentile(frame_ms, 95)), 4), "ms", len(frame_ms)])
                perf_writer.writerow(["frame_time_p99", round(float(np.percentile(frame_ms, 99)), 4), "ms", len(frame_ms)])
                perf_writer.writerow(["frame_time_max", round(float(max(frame_ms)), 4), "ms", len(frame_ms)])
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
