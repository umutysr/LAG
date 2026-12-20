#!/usr/bin/env python3
"""Live Android capture and movement/animation verification for Stage 04.8.2."""
from __future__ import annotations

import json
import socket
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "REVIEW/stage_04_8_2"
SERIAL = "emulator-5556"
PACKAGE = "com.umutyasar.lag.stage046qa"
QA_APK = Path("/tmp/LAG_04_8_2_QA.apk")
DIRECTIONS = [("n", 0, -1), ("ne", 1, -1), ("e", 1, 0), ("se", 1, 1), ("s", 0, 1), ("sw", -1, 1), ("w", -1, 0), ("nw", -1, -1)]


def adb(serial: str, *args: str, check: bool = True) -> str:
    result = subprocess.run(["adb", "-s", SERIAL, *args], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30)
    if check and result.returncode:
        raise RuntimeError(f"adb failed: {args}\n{result.stdout}")
    return result.stdout


def capture(path: Path) -> None:
    path.write_bytes(subprocess.check_output(["adb", "-s", SERIAL, "exec-out", "screencap", "-p"], timeout=10))


def wait_game(timeout: int = 120) -> None:
    deadline = time.time() + timeout
    while time.time() < deadline:
        focus = adb(SERIAL, "shell", "dumpsys", "window", check=False)
        if PACKAGE in focus and "GodotAppLauncher" in focus:
            return
        time.sleep(1)
    raise TimeoutError(f"{PACKAGE} did not reach foreground")


def rpc(request: dict, timeout: float = 30.0) -> dict:
    payload = (json.dumps(request, separators=(",", ":")) + "\n").encode()
    deadline = time.time() + timeout
    last_error = None
    while time.time() < deadline:
        try:
            with socket.create_connection(("127.0.0.1", 27841), timeout=4) as client:
                client.settimeout(timeout)
                client.sendall(payload)
                data = bytearray()
                while b"\n" not in data:
                    block = client.recv(8192)
                    if not block:
                        break
                    data.extend(block)
                if data:
                    return json.loads(bytes(data).split(b"\n", 1)[0])
        except (OSError, json.JSONDecodeError) as exc:
            last_error = exc
        time.sleep(0.15)
    raise RuntimeError(f"QA RPC timed out: {last_error}")


def start_record(name: str, seconds: int = 40) -> tuple[subprocess.Popen, str]:
    remote = f"/sdcard/{Path(name).stem}.mp4"
    proc = subprocess.Popen(["adb", "-s", SERIAL, "shell", "screenrecord", "--bit-rate", "6000000", "--time-limit", str(seconds), remote], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.0)
    return proc, remote


def finish_record(proc: subprocess.Popen, remote: str, name: str) -> None:
    try:
        proc.wait(timeout=50)
    except subprocess.TimeoutExpired:
        proc.terminate()
        proc.wait(timeout=4)
    adb(SERIAL, "pull", remote, str(OUT / name))
    adb(SERIAL, "shell", "rm", "-f", remote, check=False)


def wait_cell(cell: list[float], timeout: float = 12) -> dict:
    deadline = time.time() + timeout
    last = {}
    while time.time() < deadline:
        last = rpc({"command": "status"}, timeout=5)
        if [round(float(v)) for v in last.get("cell", [])] == [int(cell[0]), int(cell[1])] and not last.get("nav_active"):
            return last
        time.sleep(0.18)
    raise TimeoutError(f"Android move did not settle at {cell}: {last}")


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(["adb", "-s", SERIAL, "install", "-r", str(QA_APK)], check=True)
    adb(SERIAL, "forward", "tcp:27841", "tcp:27841")
    adb(SERIAL, "shell", "am", "force-stop", PACKAGE)
    adb(SERIAL, "logcat", "-c")
    adb(SERIAL, "shell", "am", "start", "-n", f"{PACKAGE}/com.godot.game.GodotAppLauncher")
    wait_game()
    deadline = time.time() + 40
    while time.time() < deadline:
        if "QA_CONTROL_READY" in adb(SERIAL, "logcat", "-d", "-s", "godot:I", check=False):
            break
        time.sleep(0.5)
    else:
        raise TimeoutError("Android QA control endpoint did not start")

    initial = rpc({"command": "status"}, 20)
    if not initial.get("ok"):
        raise RuntimeError(f"QA gameplay scene did not initialize: {initial}")
    posed = rpc({"command": "pose", "name": "idle"}, 10)
    if not posed.get("ok"):
        raise RuntimeError(f"Could not clear QA overlay for live capture: {posed}")
    capture(OUT / "android_walk_start.png")
    proc, remote = start_record("eight_direction_walk_android.mp4", 15)
    movement_rows = []
    for lap in range(1):
        for name, dx, dy in DIRECTIONS:
            before = rpc({"command": "status"}, 5)
            neighbors = rpc({"command": "walkable_neighbors"}, 5)["neighbors"]
            origin = [round(float(v)) for v in before["cell"]]
            dest = [origin[0] + dx, origin[1] + dy]
            neighbor = next((item for item in neighbors if [int(v) for v in item["cell"]] == dest), None)
            if neighbor is None:
                raise RuntimeError(f"Expected {name} neighbor missing at {origin}: {neighbors}")
            command = rpc({"command": "walk_to", "x": neighbor["world"][0], "y": neighbor["world"][1]}, 8)
            if not command.get("ok"):
                raise RuntimeError(f"{name} move rejected: {command}")
            after = wait_cell(dest)
            delta = int(after["turn_number"]) - int(before["turn_number"])
            if delta != 1 or float(after.get("center_error", 0.0)) > 0.05:
                raise RuntimeError(f"{name} movement transition failed turn/center check: {after}")
            movement_rows.append((lap + 1, name, origin, dest, command.get("steps"), delta, after.get("animation"), "PASS"))
            time.sleep(0.18)
    finish_record(proc, remote, "eight_direction_walk_android.mp4")

    from csv import writer
    with (OUT / "ANDROID_EIGHT_DIRECTION_MOVEMENT.csv").open("w", newline="") as handle:
        out = writer(handle)
        out.writerow(["lap", "direction", "from_cell", "to_cell", "path_steps", "turn_delta", "animation", "result"])
        out.writerows(movement_rows)

    # Live 100× start/stop transitions run in the Android game process. Root
    # remains fixed: this isolates sprite scale, facing, and turn neutrality.
    capture(OUT / "android_transition_start.png")
    proc, remote = start_record("movement_start_stop_android.mp4", 20)
    cycle_result = rpc({"command": "locomotion_start_stop", "cycles": 100}, timeout=30)
    if not cycle_result.get("ok"):
        raise RuntimeError(f"100-cycle transition QA failed: {cycle_result}")
    finish_record(proc, remote, "movement_start_stop_android.mp4")
    capture(OUT / "android_transition_end.png")
    (OUT / "ANDROID_TRANSITION_CYCLE_RESULT.json").write_text(json.dumps(cycle_result, indent=2) + "\n")
    print(f"ANDROID_8DIR_PASS movements={len(movement_rows)} directions=8 turns=1-per-tile")
    print(f"ANDROID_START_STOP_PASS cycles={cycle_result['cycles']} scale={cycle_result['scale']} turns_unchanged={cycle_result['turns_unchanged']} root_locked={cycle_result['root_locked']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
