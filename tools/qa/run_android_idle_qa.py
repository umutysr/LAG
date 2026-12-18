#!/usr/bin/env python3
"""Real Android touch verification of the production idle SpriteFrames on QA harness."""
import csv, re, subprocess, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'REVIEW/stage_04_6'
ADB = 'adb'
WEAPONS = {'unarmed': ('YUMRUK', 74), 'sword': ('KILIÇ', 180)}
DIRECTIONS = {'n': 48, 'ne': 138, 'e': 227, 'se': 316, 's': 402, 'sw': 490, 'w': 578, 'nw': 666}

def run(*args: str) -> str:
    return subprocess.check_output([ADB, *args], text=True, stderr=subprocess.STDOUT)

def tap(x: int, y: int) -> None:
    run('shell', 'input', 'tap', str(x), str(y))
    time.sleep(0.8)

def latest_idle_log() -> str:
    log = run('logcat', '-d', '-s', 'godot:*')
    matches = re.findall(r'QA_IDLE_DIRECTION dir=(\w+) animation=(\w+) armed=(\w+) position=\(([^)]*)\) turn=(\d+)', log)
    if not matches:
        return ''
    return '|'.join(matches[-1])

rows=[]
OUT.mkdir(parents=True, exist_ok=True)
run('shell', 'am', 'force-stop', 'com.umutyasar.lag.stage046qa')
run('logcat', '-c')
run('shell', 'am', 'start', '-n', 'com.umutyasar.lag.stage046qa/com.godot.game.GodotAppLauncher')
deadline = time.time() + 60
while time.time() < deadline:
    boot_log = run('logcat', '-d')
    if 'STAGE45_TRACE' in boot_log:
        time.sleep(3)
        break
    time.sleep(2)
else:
    raise RuntimeError('QA game scene did not finish initialization within 60 seconds')
foreground = run('shell', 'dumpsys', 'activity', 'activities')
if 'com.umutyasar.lag.stage046qa/com.godot.game.GodotAppLauncher' not in foreground:
    raise RuntimeError('Stage 04.6 QA app is not foreground; refusing to consume stale log records')
for state, (label, x_weapon) in WEAPONS.items():
    run('logcat', '-c')
    tap(x_weapon, 185)
    time.sleep(1.5)
    for direction, x_direction in DIRECTIONS.items():
        record_text = ''
        for _attempt in range(4):
            tap(x_direction, 238)
            deadline = time.time() + 2.0
            while time.time() < deadline:
                record_text = latest_idle_log()
                if record_text and record_text.split('|')[0] == direction:
                    break
                time.sleep(0.25)
            if record_text and record_text.split('|')[0] == direction:
                break
        if not record_text:
            raise RuntimeError(f'QA_IDLE_DIRECTION debug record absent for {direction}')
        record = record_text.split('|')
        expected = f'idle_{direction}'
        expected_armed = 'true' if state != 'unarmed' else 'false'
        okay = record[0] == direction and record[1] == expected and record[2] == expected_armed and record[4] == '0'
        screenshot = OUT / f'idle_android_{state}_{direction}.png'
        data = subprocess.check_output([ADB, 'exec-out', 'screencap', '-p'])
        screenshot.write_bytes(data)
        rows.append({'equipment':state,'direction':direction,'clip':record[1], 'armed':record[2], 'turn':record[4], 'position':record[3], 'status':'PASS' if okay else 'FAIL', 'screenshot':screenshot.name})
        print(f"{state}/{direction}: {record[1]} turn={record[4]} {'PASS' if okay else 'FAIL'}")
with (OUT/'IDLE_ANDROID_MATRIX.csv').open('w', newline='') as f:
    writer=csv.DictWriter(f, fieldnames=rows[0].keys()); writer.writeheader(); writer.writerows(rows)
if not all(r['status']=='PASS' for r in rows):
    raise SystemExit(1)
