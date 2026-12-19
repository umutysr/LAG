#!/usr/bin/env python3
"""Inject two simultaneous Android Emulator touch pointers and check game state."""
from __future__ import annotations
import json, socket, subprocess, time
from pathlib import Path

SERIAL = "emulator-5556"
PACKAGE = "com.umutyasar.lag.stage046qa"
OUT = Path("REVIEW/stage_04_8_1")


def adb(*args: str) -> str:
    return subprocess.run(["adb", "-s", SERIAL, *args], check=True, text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=12).stdout


def rpc(command: dict) -> dict:
    for _ in range(10):
        try:
            with socket.create_connection(("127.0.0.1", 27841), timeout=4) as client:
                client.settimeout(5)
                client.sendall((json.dumps(command) + "\n").encode())
                data = b""
                while b"\n" not in data:
                    part = client.recv(65536)
                    if not part: break
                    data += part
            if data: return json.loads(data.split(b"\n", 1)[0])
        except (OSError, json.JSONDecodeError): pass
        time.sleep(.1)
    raise RuntimeError("Godot QA RPC returned no state")


def raw(x: int, y: int) -> tuple[int, int]:
    return round(x * 32767 / 900), round(y * 32767 / 1600)


def emit(*events: str) -> None:
    adb("emu", "event", "send", *events)


def pinch(start_distance: int, end_distance: int, tracking: int) -> None:
    center_x, center_y = 450, 820
    x1, y = raw(center_x - start_distance // 2, center_y)
    x2, _ = raw(center_x + start_distance // 2, center_y)
    nx1, _ = raw(center_x - end_distance // 2, center_y)
    nx2, _ = raw(center_x + end_distance // 2, center_y)
    emit("EV_ABS:ABS_Z:1", f"EV_ABS:ABS_X:{x1}", f"EV_ABS:ABS_Y:{y}",
         "EV_ABS:ABS_MT_SLOT:0", f"EV_ABS:ABS_MT_TRACKING_ID:{tracking}",
         "EV_ABS:ABS_MT_TOOL_TYPE:0",
         f"EV_ABS:ABS_MT_POSITION_X:{x1}", f"EV_ABS:ABS_MT_POSITION_Y:{y}",
         "EV_ABS:ABS_MT_TOUCH_MAJOR:40", "EV_ABS:ABS_MT_PRESSURE:512",
         "EV_ABS:ABS_MT_SLOT:1", f"EV_ABS:ABS_MT_TRACKING_ID:{tracking+1}",
         "EV_ABS:ABS_MT_TOOL_TYPE:0",
         f"EV_ABS:ABS_MT_POSITION_X:{x2}", f"EV_ABS:ABS_MT_POSITION_Y:{y}",
         "EV_ABS:ABS_MT_TOUCH_MAJOR:40", "EV_ABS:ABS_MT_PRESSURE:512", "EV_SYN:0:0")
    time.sleep(0.15)
    emit("EV_ABS:ABS_MT_SLOT:0", f"EV_ABS:ABS_MT_POSITION_X:{nx1}",
         "EV_ABS:ABS_MT_SLOT:1", f"EV_ABS:ABS_MT_POSITION_X:{nx2}",
         f"EV_ABS:ABS_X:{nx1}", "EV_SYN:0:0")
    time.sleep(0.15)
    emit("EV_ABS:ABS_MT_SLOT:0", "EV_ABS:ABS_MT_TRACKING_ID:-1",
         "EV_ABS:ABS_MT_SLOT:1", "EV_ABS:ABS_MT_TRACKING_ID:-1",
         "EV_ABS:ABS_Z:0", "EV_SYN:0:0")
    time.sleep(0.4)


OUT.mkdir(parents=True, exist_ok=True)
adb("forward", "tcp:27841", "tcp:27841")
before = rpc({"command": "status"})
Path(OUT / "multitouch_before.png").write_bytes(subprocess.run(
    ["adb", "-s", SERIAL, "exec-out", "screencap", "-p"], check=True,
    stdout=subprocess.PIPE, timeout=10).stdout)
pinch(360, 180, 501) # zoom out toward 11 columns
mid = rpc({"command": "status"})
Path(OUT / "multitouch_zoom_out.png").write_bytes(subprocess.run(
    ["adb", "-s", SERIAL, "exec-out", "screencap", "-p"], check=True,
    stdout=subprocess.PIPE, timeout=10).stdout)
pinch(180, 360, 601) # zoom in toward 9 columns
end = rpc({"command": "status"})
Path(OUT / "multitouch_after.png").write_bytes(subprocess.run(
    ["adb", "-s", SERIAL, "exec-out", "screencap", "-p"], check=True,
    stdout=subprocess.PIPE, timeout=10).stdout)
result = {
    "before": {k: before[k] for k in ("position", "turn_number", "touch_count", "camera_columns", "camera_setting")},
    "zoom_out": {k: mid[k] for k in ("position", "turn_number", "touch_count", "camera_columns", "camera_setting")},
    "zoom_in": {k: end[k] for k in ("position", "turn_number", "touch_count", "camera_columns", "camera_setting")},
}
result["no_unintended_movement_or_turn_consumption"] = (
    before["position"] == mid["position"] == end["position"] and
    before["turn_number"] == mid["turn_number"] == end["turn_number"] and
    before["touch_count"] == mid["touch_count"] == end["touch_count"])
result["zoom_changed"] = (float(mid["camera_columns"]) != float(before["camera_columns"]) or
                          float(end["camera_columns"]) != float(mid["camera_columns"]))
result["pass"] = (result["no_unintended_movement_or_turn_consumption"] and
                  before["turn_number"] == mid["turn_number"] == end["turn_number"] and
                  before["touch_count"] == mid["touch_count"] == end["touch_count"] and
                  result["zoom_changed"] and
                  9.0 <= float(mid["camera_columns"]) <= 11.0 and
                  9.0 <= float(end["camera_columns"]) <= 11.0 and
                  float(mid["camera_columns"]) > float(before["camera_columns"]) and
                  float(end["camera_columns"]) < float(mid["camera_columns"]))
(OUT / "MULTITOUCH_TEST.json").write_text(json.dumps(result, indent=2) + "\n")
print(json.dumps(result, indent=2))
if not result["pass"]: raise SystemExit(1)
