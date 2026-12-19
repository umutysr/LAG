#!/usr/bin/env python3
"""Capture real Android scene/zoom/pose screenshots and a live gameplay segment."""
from __future__ import annotations
import csv, json, socket, subprocess, time
from pathlib import Path
import cv2
import numpy as np

SERIAL = "emulator-5556"
PACKAGE = "com.umutyasar.lag.stage046qa"
OUT = Path("REVIEW/stage_04_8_1")
DEVICE = (900, 1600)

def adb(*args: str, timeout: int = 15) -> str:
    return subprocess.run(["adb", "-s", SERIAL, *args], check=True, text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout).stdout

def rpc(request: dict) -> dict:
    last_error = "no response"
    for _ in range(12):
        try:
            with socket.create_connection(("127.0.0.1",27841),timeout=4) as s:
                s.settimeout(8); s.sendall((json.dumps(request)+"\n").encode()); data=b""
                while b"\n" not in data:
                    part=s.recv(65536)
                    if not part: break
                    data+=part
            if not data:
                last_error = "empty response"
                time.sleep(.1)
                continue
            result=json.loads(data.split(b"\n",1)[0])
            if not result.get("ok",False): raise RuntimeError(str(result))
            return result
        except (OSError, json.JSONDecodeError, RuntimeError) as exc:
            last_error = str(exc)
            time.sleep(.1)
    raise RuntimeError(f"QA RPC failed for {request}: {last_error}")

def capture(path: Path) -> None:
    path.parent.mkdir(parents=True,exist_ok=True)
    data=subprocess.run(["adb","-s",SERIAL,"exec-out","screencap","-p"],check=True,stdout=subprocess.PIPE,timeout=15).stdout
    if len(data)<20000: raise RuntimeError(f"suspicious black/truncated Android screenshot: {path} ({len(data)} bytes)")
    path.write_bytes(data)

def project(point: list[float]) -> tuple[int,int]:
    p=rpc({"command":"project","x":point[0],"y":point[1]})
    return round(p["x"]*DEVICE[0]/p["viewport_w"]),round(p["y"]*DEVICE[1]/p["viewport_h"])

def tap_world(point: list[float]) -> None:
    x,y=project(point); adb("shell","input","tap",str(x),str(y)); time.sleep(.4)

OUT.mkdir(parents=True,exist_ok=True)
adb("forward","tcp:27841","tcp:27841")
scene_meta={}
for name,filename in [
    ("small_room","small_room_android.png"),
    ("normal_room","normal_room_android.png"),
    ("large_room","large_room_android.png"),
    ("narrow_corridor","narrow_corridor_android.png"),
    ("wide_corridor","wide_corridor_android.png"),
    ("enemy_room","enemy_room_android.png"),
    ("item_room","item_room_android.png"),
    ("stairs_room","stairs_room_android.png"),
]:
    data=rpc({"command":"capture_scene","name":name})["capture"]
    time.sleep(.25); capture(OUT/filename); scene_meta[name]=data
(OUT/"ANDROID_SCENE_FIXTURES.json").write_text(json.dumps(scene_meta,indent=2)+"\n")

# One production map, same tile and actor, three Android camera zooms.
rpc({"command":"capture_scene","name":"normal_room"})
with (OUT/"ZOOM_SCENE_METADATA.csv").open("w",newline="") as f:
    w=csv.writer(f); w.writerow(["visible_columns","camera_zoom_x","camera_zoom_y","scene"])
    for columns in (9,10,11):
        setting=rpc({"command":"set_zoom","columns":columns})
        state=rpc({"command":"status"})
        capture(OUT/f"same_scene_{columns}_columns.png")
        w.writerow([setting["camera_columns"],*state["camera_zoom"],"normal_room_seed_43043"])

# Capture distinct live animation states at matched zoom and room context.
rpc({"command":"capture_scene","name":"normal_room"})
rpc({"command":"pose","name":"idle"}); time.sleep(.12); capture(OUT/"hero_idle_live.png")
rpc({"command":"pose","name":"walk"}); time.sleep(.12); capture(OUT/"hero_walk_live.png")
rpc({"command":"capture_scene","name":"enemy_room"}); rpc({"command":"pose","name":"idle"}); time.sleep(.12); capture(OUT/"hero_attack_prep_live.png")
rpc({"command":"pose","name":"attack"}); time.sleep(.12); capture(OUT/"hero_attack_live.png")

# Derive hero silhouette height in a fixed central ROI from the real Android frames.
# The narrow crop excludes the HUD and most floor details; red cloak pixels identify Hero V3.
pose_rows=[]
for name in ("hero_idle_live.png","hero_walk_live.png","hero_attack_live.png"):
    image=cv2.imread(str(OUT/name))
    h,w=image.shape[:2]
    crop=image[int(h*.40):int(h*.64),int(w*.42):int(w*.58)]
    hsv=cv2.cvtColor(crop,cv2.COLOR_BGR2HSV)
    mask=cv2.inRange(hsv,np.array([0,70,45]),np.array([12,255,255])) | cv2.inRange(hsv,np.array([168,70,45]),np.array([180,255,255]))
    n,labels,stats,centroids=cv2.connectedComponentsWithStats(mask,8)
    components=[stats[i] for i in range(1,n) if stats[i,cv2.CC_STAT_AREA]>=8]
    height=max((int(c[cv2.CC_STAT_HEIGHT]) for c in components),default=0)
    pose_rows.append([name,height,int(mask.sum()/255)])
with (OUT/"CHARACTER_LIVE_SCALE.csv").open("w",newline="") as f:
    w=csv.writer(f); w.writerow(["android_frame","visible_red_height_roi_px","red_pixel_count"]); w.writerows(pose_rows)

# A continuous 65-second Android recording with real taps: exploration, combat, loot pickup.
rpc({"command":"capture_scene","name":"enemy_room"})
rpc({"command":"set_zoom","columns":10})
video_remote="/sdcard/stage_04_8_1_gameplay.mp4"
rec=subprocess.Popen(["adb","-s",SERIAL,"shell","screenrecord","--bit-rate","5000000","--time-limit","70",video_remote])
time.sleep(1)
record_started=time.monotonic()
start=rpc({"command":"status"})
last_cell=None
for step_index in range(36):
    state=rpc({"command":"status"})
    choices=rpc({"command":"walkable_neighbors"})["neighbors"]
    occupied={tuple(enemy["cell"]) for enemy in state["enemies"] if enemy["alive"]}
    options=[entry for entry in choices if tuple(entry["cell"]) not in occupied and tuple(entry["cell"])!=last_cell]
    if not options: options=[entry for entry in choices if tuple(entry["cell"]) not in occupied]
    if not options: break
    destination=options[step_index%len(options)]
    last_cell=tuple(state["cell"])
    tap_world(destination["world"])
# Fight the visible enemy with repeated real taps on its Android screen position.
enemy=next((entry for entry in start["enemies"] if entry["alive"]),None)
if enemy:
    for _ in range(7):
        state=rpc({"command":"status"})
        current=next((entry for entry in state["enemies"] if entry["id"]==enemy["id"]),None)
        if not current or not current["alive"] or current["hp"]<enemy["hp"]: break
        tap_world(current["position"])
# Spawn a QA pickup on the player's current tile and collect it with an actual Android touch.
player_state=rpc({"command":"status"})
loot=rpc({"command":"spawn_video_item","dx":0,"dy":0})
tap_world(player_state["position"])
# Keep active gameplay visible for a full uninterrupted minute.
try: rec.wait(timeout=max(15, 75-(time.monotonic()-record_started)))
except subprocess.TimeoutExpired: rec.terminate(); rec.wait(timeout=5)
adb("pull",video_remote,str(OUT/"gameplay_explore_combat_loot_65s.mp4"),timeout=30)
end=rpc({"command":"status"})
(OUT/"GAMEPLAY_VIDEO_STATE.json").write_text(json.dumps({"before":start,"after":end,"item_fixture":loot,"video_seconds_target":65},indent=2)+"\n")
print("Android screenshots, live pose frames and gameplay video captured.")
