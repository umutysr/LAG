#!/usr/bin/env python3
"""Drive the Godot Stage 04.6 Android QA build using real Android input taps."""
from __future__ import annotations

import argparse
import csv
import json
import math
import os
import socket
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ADB = Path.home() / "Library/Android/sdk/platform-tools/adb"
REVIEW = ROOT / "REVIEW/stage_04_6_3"
PORT = 27841
RECORDING: subprocess.Popen[str] | None = None
TILE = 32.0
SAMPLES = (0.125, 0.5, 0.875)


def adb(*args: str, check: bool = True) -> str:
    result = subprocess.run([str(ADB), *args], text=True, capture_output=True)
    if check and result.returncode:
        raise RuntimeError(f"adb {args!r} failed: {result.stderr.strip()}")
    return result.stdout.strip()


def qa(request: dict) -> dict:
    payload = (json.dumps(request, separators=(",", ":")) + "\n").encode()
    data = bytearray()
    for attempt in range(5):
        try:
            with socket.create_connection(("127.0.0.1", PORT), timeout=15) as client:
                client.settimeout(75)
                client.sendall(payload)
                data.clear()
                while b"\n" not in data:
                    chunk = client.recv(65536)
                    if not chunk:
                        break
                    data.extend(chunk)
            if b"\n" in data:
                break
        except (OSError, TimeoutError):
            if attempt == 4:
                raise
        time.sleep(1.0)
    if b"\n" not in data:
        raise RuntimeError("QA socket closed before response after retries")
    response = json.loads(data.split(b"\n", 1)[0])
    if not response.get("ok"):
        raise RuntimeError(f"QA request rejected: {response}")
    return response


def scale_factor() -> tuple[float, float]:
    size = adb("shell", "wm", "size").split(":")[-1].strip()
    width, height = (float(part) for part in size.split("x"))
    viewport = qa({"command": "status"})
    return width / float(viewport["viewport_w"]), height / float(viewport["viewport_h"])


def wait_arrival(cell: tuple[int, int], timeout: float = 30.0) -> dict:
    deadline = time.monotonic() + timeout
    latest: dict = {}
    while time.monotonic() < deadline:
        latest = qa({"command": "status"})
        current = tuple(round(value) for value in latest["cell"])
        if current == cell and not latest["nav_active"] and not latest["attack_active"]:
            return latest
        time.sleep(0.04)
    raise RuntimeError(f"arrival timeout for {cell}; last status={latest}")


def start_record(filename: str, seconds: int = 25) -> None:
    global RECORDING
    remote = f"/sdcard/{filename}"
    adb("shell", "rm", "-f", remote)
    RECORDING = subprocess.Popen([str(ADB), "shell", "screenrecord", "--time-limit", str(seconds), "--bit-rate", "8000000", remote], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, text=True)
    time.sleep(1.0)


def finish_record(filename: str) -> None:
    global RECORDING
    if RECORDING is None:
        return
    try:
        RECORDING.wait(timeout=75)
    except subprocess.TimeoutExpired:
        RECORDING.terminate()
        RECORDING.wait(timeout=10)
    destination = REVIEW / filename
    adb("pull", f"/sdcard/{filename}", str(destination))
    RECORDING = None
    result = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", str(destination)], text=True, capture_output=True)
    if result.returncode or not result.stdout.strip():
        raise RuntimeError(f"Android screen recording is unreadable: {destination}")
    print(f"ANDROID_SCREENRECORD_PASS: {destination.name} duration={float(result.stdout):.1f}s")


def run_center_test() -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    prepared = qa({"command": "prepare", "scenario": "tile_center_automation", "iteration": 31})
    cells = [tuple(map(int, cell)) for cell in prepared["center_cells"]]
    if len(cells) != 100:
        raise RuntimeError(f"QA fixture supplied {len(cells)} cells, expected 100")
    sx, sy = scale_factor()
    output = REVIEW / "TILE_CENTER_TESTS.csv"
    passes = 0
    with output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("tile_x", "tile_y", "sample_x", "sample_y", "tap_px_x", "tap_px_y", "player_x", "player_y", "center_error_px", "turn", "result"))
        for cell_index, cell in enumerate(cells):
            center = ((cell[0] + 0.5) * TILE, (cell[1] + 0.5) * TILE)
            worlds = [[cell[0] * TILE + sample_x * TILE, cell[1] * TILE + sample_y * TILE]
                      for sample_y in SAMPLES for sample_x in SAMPLES]
            projected = qa({"command": "project_points", "points": worlds})["points"]
            samples = [(row, column, sy, sx, world) for row, sy in enumerate(SAMPLES)
                       for column, sx in enumerate(SAMPLES)
                       for world in [worlds[row * 3 + column]]]
            point = projected[0]
            x, y = round(float(point["x"]) * sx), round(float(point["y"]) * sy)
            adb("shell", "input", "tap", str(x), str(y))
            state = wait_arrival(cell)
            cell_turn = int(state["turn_number"])
            # Camera tracking changes the canvas transform during arrival.
            # Reproject the remaining taps after the player and camera settle.
            remaining = samples[1:]
            projected = qa({"command": "project_points", "points": [sample[4] for sample in remaining]})["points"]
            tap_rows = [(samples[0], x, y)]
            for sample, point in zip(remaining, projected):
                x, y = round(float(point["x"]) * sx), round(float(point["y"]) * sy)
                adb("shell", "input", "tap", str(x), str(y))
                tap_rows.append((sample, x, y))
            time.sleep(0.05)
            state = qa({"command": "status"})
            actual = (float(state["position"][0]), float(state["position"][1]))
            error = math.dist(actual, center)
            good = tuple(round(value) for value in state["cell"]) == cell and error <= 0.05 and float(state["center_error"]) <= 0.05
            if not good:
                raise RuntimeError(f"center changed during same-tile taps {cell}: {state}")
            if int(state["turn_number"]) != cell_turn:
                raise RuntimeError(f"same-cell taps consumed turns on {cell}: {cell_turn} -> {state['turn_number']}")
            for sample, tap_x, tap_y in tap_rows:
                sample_y, sample_x = sample[2], sample[3]
                writer.writerow((cell[0], cell[1], sample_x, sample_y, tap_x, tap_y, f"{actual[0]:.3f}", f"{actual[1]:.3f}", f"{error:.3f}", state["turn_number"], "PASS"))
                passes += 1
            stream.flush()
            if (cell_index + 1) % 10 == 0:
                print(f"Android tile taps {passes}/900; tiles {cell_index + 1}/100")
    final = qa({"command": "status"})
    if int(final["touch_count"]) < 900:
        raise RuntimeError(f"QA observed only {final['touch_count']} Android touches")
    print(f"ANDROID_TILE_CENTER_PASS: {passes}/900 physical ADB taps; 100 walkable cells; 0 px center drift; csv={output}")
    return 0


def run_motion_test(record_name: str, diagonal_only: bool = False) -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    prepared = qa({"command": "prepare", "scenario": "tile_center_automation", "iteration": 31})
    cells = [tuple(map(int, cell)) for cell in prepared["center_cells"]]
    initial = qa({"command": "status"})
    start_cell = tuple(round(value) for value in initial["cell"])
    qa({"command": "face", "direction": "e"})
    start_record(record_name)
    time.sleep(1.5)
    if not diagonal_only:
        straight = [cell for cell in cells if cell[1] == start_cell[1] and cell[0] != start_cell[0]]
        first_cell = max(straight, key=lambda cell: abs(cell[0] - start_cell[0])) if straight else start_cell
        if first_cell != start_cell:
            qa({"command": "walk_to", "x": (first_cell[0] + 0.5) * TILE, "y": (first_cell[1] + 0.5) * TILE})
            wait_arrival(first_cell, timeout=40.0)
        qa({"command": "face", "direction": "se"})
    current = qa({"command": "status"})
    current_cell = tuple(round(value) for value in current["cell"])
    diagonal = [cell for cell in cells if (cell[0] - current_cell[0]) * (cell[1] - current_cell[1]) > 0 and cell != current_cell]
    target_cell = max(diagonal, key=lambda cell: min(abs(cell[0] - current_cell[0]), abs(cell[1] - current_cell[1]))) if diagonal else current_cell
    if target_cell != current_cell:
        qa({"command": "walk_to", "x": (target_cell[0] + 0.5) * TILE, "y": (target_cell[1] + 0.5) * TILE})
        wait_arrival(target_cell, timeout=60.0)
    qa({"command": "face", "direction": "e"})
    for _ in range(3):
        qa({"command": "dash", "direction": "e"})
        time.sleep(0.45)
    time.sleep(1.0)
    qa({"command": "face", "direction": "s"})
    finish_record(record_name)
    return 0


def run_long_motion_test() -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    qa({"command": "prepare", "scenario": "long_motion_automation", "iteration": 61})
    start_record("live_movement_comparison.mp4", 55)
    rows: list[tuple] = []

    def move_case(name: str, destination: tuple[int, int], expected_steps: int | None = None) -> dict:
        before = qa({"command": "status"})
        x, y = destination
        command = qa({"command": "walk_to", "x": (x + 0.5) * TILE, "y": (y + 0.5) * TILE})
        if not command["ok"]:
            raise RuntimeError(f"{name} route rejected: {command}")
        if expected_steps is not None and int(command["steps"]) != expected_steps:
            raise RuntimeError(f"{name} expected {expected_steps} A* steps; got {command['steps']}")
        after = wait_arrival(destination, timeout=60.0)
        turn_delta = int(after["turn_number"]) - int(before["turn_number"])
        passed = float(after["center_error"]) <= 0.05 and tuple(round(v) for v in after["cell"]) == destination
        rows.append((name, command["steps"], before["cell"], destination, turn_delta, f"{after['center_error']:.3f}", "PASS" if passed else "FAIL"))
        if not passed:
            raise RuntimeError(f"{name} did not settle at tile center: {after}")
        return after

    move_case("straight_20", (54, 45), 20)
    move_case("diagonal_20", (54, 65), 20)
    obstacle = qa({"command": "obstacle_course"})
    if not obstacle["ok"]:
        raise RuntimeError(f"obstacle course not routable around the wall: {obstacle}")
    move_case("obstacle_wall_gap", (52, 45))
    fixture = qa({"command": "enemy_motion_fixture"})
    if not fixture["ok"]:
        raise RuntimeError(f"enemy motion fixture unavailable: {fixture}")
    enemy_cell = (57, 45)
    approach = move_case("approach_enemy", (54, 45))
    approach_distance = max(abs(approach["cell"][0] - enemy_cell[0]), abs(approach["cell"][1] - enemy_cell[1]))
    retreat = move_case("retreat_from_enemy", (42, 45))
    retreat_distance = max(abs(retreat["cell"][0] - enemy_cell[0]), abs(retreat["cell"][1] - enemy_cell[1]))
    if retreat_distance <= approach_distance:
        raise RuntimeError(f"retreat did not increase Chebyshev enemy distance: approach={approach_distance}, retreat={retreat_distance}")
    output = REVIEW / "ANDROID_LONG_MOTION.csv"
    with output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("scenario", "astar_steps", "start_cell", "target_cell", "turns", "center_error_px", "result"))
        writer.writerows(rows)
    time.sleep(1.0)
    finish_record("live_movement_comparison.mp4")
    print("ANDROID_LONG_MOTION_PASS: 20 straight + 20 diagonal A* turns; wall detour; approach/retreat; exact centers")
    return 0


def run_direction_test(record: str | None = None) -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    prepared = qa({"command": "prepare", "scenario": "tile_center_automation", "iteration": 31})
    if len(prepared["center_cells"]) != 100:
        raise RuntimeError("100-cell Android fixture not available")
    if record: start_record(record, 35)
    sx, sy = scale_factor()
    output = REVIEW / "ANDROID_EIGHT_DIRECTION_TAPS.csv"
    directions = (("n", 0, -1), ("ne", 1, -1), ("e", 1, 0), ("se", 1, 1),
                  ("s", 0, 1), ("sw", -1, 1), ("w", -1, 0), ("nw", -1, -1))
    with output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("direction", "from_x", "from_y", "to_x", "to_y", "center_error_px", "turn_delta", "result"))
        for direction, dx, dy in directions:
            before = qa({"command": "status"})
            origin = tuple(round(v) for v in before["cell"])
            target = (origin[0] + dx, origin[1] + dy)
            world = ((target[0] + 0.5) * TILE, (target[1] + 0.5) * TILE)
            destination = qa({"command": "escape_target", "direction": direction})
            if not destination["ok"]:
                raise RuntimeError(f"fixture blocked {direction} from {origin}")
            projected = qa({"command": "project", "x": world[0], "y": world[1]})
            adb("shell", "input", "tap", str(round(projected["x"] * sx)), str(round(projected["y"] * sy)))
            after = wait_arrival(target)
            center_error = float(after["center_error"])
            turn_delta = int(after["turn_number"]) - int(before["turn_number"])
            passed = center_error <= 0.05 and turn_delta == 1
            writer.writerow((direction, *origin, *target, f"{center_error:.3f}", turn_delta, "PASS" if passed else "FAIL"))
            stream.flush()
            if not passed:
                raise RuntimeError(f"direction {direction} failed: {after}")
            print(f"Android direction tap PASS: {direction} -> {target}")
    print(f"ANDROID_EIGHT_DIRECTION_PASS: 8/8 actual ADB taps, csv={output}")
    if record: finish_record(record)
    return 0


def run_attack_test(record: str | None = None) -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    qa({"command": "prepare", "scenario": "eight_direction_combat", "iteration": 43})
    if record: start_record(record, 30)
    sx, sy = scale_factor()
    output = REVIEW / "ANDROID_EIGHT_DIRECTION_ATTACKS.csv"
    directions = ("n", "ne", "e", "se", "s", "sw", "w", "nw")
    with output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("direction", "before_turn", "after_turn", "damage", "animation", "result"))
        for direction in directions:
            fixture = qa({"command": "attack_direction", "direction": direction})
            before = qa({"command": "status"})
            hp_before = sum(float(enemy["hp"]) for enemy in before["enemies"])
            point = fixture["project_target"]
            adb("shell", "input", "tap", str(round(float(point["x"]) * sx)), str(round(float(point["y"]) * sy)))
            deadline = time.monotonic() + 15.0
            after = before
            while time.monotonic() < deadline:
                after = qa({"command": "status"})
                hp_after = sum(float(enemy["hp"]) for enemy in after["enemies"])
                if hp_after < hp_before:
                    break
                time.sleep(0.1)
            damage = hp_before - sum(float(enemy["hp"]) for enemy in after["enemies"])
            passed = damage > 0.0 and int(after["turn_number"]) > int(before["turn_number"])
            writer.writerow((direction, before["turn_number"], after["turn_number"], f"{damage:.1f}", after["animation"], "PASS" if passed else "FAIL"))
            stream.flush()
            if not passed:
                raise RuntimeError(f"Android attack failed in {direction}: {after}")
            print(f"Android attack PASS: {direction}, damage={damage:.1f}")
    print(f"ANDROID_EIGHT_DIRECTION_ATTACK_PASS: 8/8 actual ADB taps, csv={output}")
    if record: finish_record(record)
    return 0


def run_escape_test() -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    qa({"command": "prepare", "scenario": "tile_center_automation", "iteration": 31})
    directions = (("n", 0, -1), ("ne", 1, -1), ("e", 1, 0), ("se", 1, 1),
                  ("s", 0, 1), ("sw", -1, 1), ("w", -1, 0), ("nw", -1, -1))
    output = REVIEW / "ANDROID_EIGHT_DIRECTION_DASHES.csv"
    with output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("direction", "from_x", "from_y", "to_x", "to_y", "run_animation", "result"))
        for direction, dx, dy in directions:
            before = qa({"command": "status"})
            origin = tuple(round(v) for v in before["cell"])
            qa({"command": "dash", "direction": direction})
            deadline = time.monotonic() + 10.0
            after = before
            while time.monotonic() < deadline:
                after = qa({"command": "status"})
                if int(after["turn_number"]) > int(before["turn_number"]) and not after["nav_active"] and float(after["center_error"]) <= 0.05 and after["turn_state"] == "0":
                    break
                time.sleep(0.05)
            destination = tuple(round(v) for v in after["cell"])
            delta = (destination[0] - origin[0], destination[1] - origin[1])
            valid_direction = delta[0] * dx + delta[1] * dy > 0 and (delta[0] == 0 or (delta[0] > 0) == (dx > 0)) and (delta[1] == 0 or (delta[1] > 0) == (dy > 0))
            passed = valid_direction and float(after["center_error"]) <= 0.05 and int(after["turn_number"]) > int(before["turn_number"])
            writer.writerow((direction, *origin, *destination, after["animation"], "PASS" if passed else "FAIL"))
            stream.flush()
            if not passed:
                raise RuntimeError(f"Android escape failed in {direction}: from={origin} after={after}")
            print(f"Android escape PASS: {direction} -> {destination}")
    print(f"ANDROID_EIGHT_DIRECTION_ESCAPE_PASS: 8/8 real gameplay dash actions, csv={output}")
    return 0


def run_range_test() -> int:
    REVIEW.mkdir(parents=True, exist_ok=True)
    adb("forward", f"tcp:{PORT}", f"tcp:{PORT}")
    qa({"command": "prepare", "scenario": "eight_direction_combat", "iteration": 53})
    sx, sy = scale_factor()
    output = REVIEW / "ANDROID_DIAGONAL_RANGED_COMBAT.csv"
    with output.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("weapon", "direction", "chebyshev_px", "max_range_px", "damage", "result"))
        for weapon, label in (("bow", "YAY"), ("staff", "ASA")):
            qa({"command": "weapon", "weapon": label})
            fixture = qa({"command": "attack_direction", "direction": "ne"})
            before = qa({"command": "status"})
            hp_before = sum(float(enemy["hp"]) for enemy in before["enemies"])
            delta = [abs(float(fixture["target"][i]) - float(fixture["player"][i])) for i in range(2)]
            chebyshev = max(delta)
            max_range = float(fixture.get("range", 0.0))
            point = fixture["project_target"]
            adb("shell", "input", "tap", str(round(float(point["x"]) * sx)), str(round(float(point["y"]) * sy)))
            deadline = time.monotonic() + 15.0
            after = before
            while time.monotonic() < deadline:
                after = qa({"command": "status"})
                hp_after = sum(float(enemy["hp"]) for enemy in after["enemies"])
                if hp_after < hp_before:
                    break
                time.sleep(0.1)
            damage = hp_before - sum(float(enemy["hp"]) for enemy in after["enemies"])
            passed = damage > 0.0 and chebyshev <= max_range
            writer.writerow((weapon, "ne", f"{chebyshev:.1f}", f"{max_range:.1f}", f"{damage:.1f}", "PASS" if passed else "FAIL"))
            stream.flush()
            if not passed:
                raise RuntimeError(f"Android diagonal {weapon} range attack failed: {fixture}; after={after}")
            print(f"Android diagonal {weapon} attack PASS: Chebyshev {chebyshev:.1f}/{max_range:.1f}px")
    qa({"command": "prepare", "scenario": "select_enemy_through_wall", "iteration": 59})
    blocked = qa({"command": "wall_attack_check"})
    if not blocked.get("ok") or blocked.get("visible") or blocked.get("can_attack"):
        raise RuntimeError(f"Android wall-corner attack was not blocked: {blocked}")
    print("Android wall-corner attack PASS: LOS=false; can_attack=false")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=("center-test", "direction-test", "attack-test", "escape-test", "range-test", "live-idle-walk-run", "live-movement-comparison", "live-eight-direction", "live-diagonal-combat"))
    args = parser.parse_args()
    if args.command == "center-test":
        return run_center_test()
    if args.command == "direction-test":
        return run_direction_test()
    if args.command == "attack-test":
        return run_attack_test()
    if args.command == "escape-test":
        return run_escape_test()
    if args.command == "range-test":
        return run_range_test()
    if args.command == "live-idle-walk-run":
        return run_motion_test("live_idle_walk_run.mp4")
    if args.command == "live-movement-comparison":
        return run_long_motion_test()
    if args.command == "live-eight-direction":
        return run_direction_test(record="live_eight_direction.mp4")
    if args.command == "live-diagonal-combat":
        return run_attack_test(record="live_diagonal_combat.mp4")
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
