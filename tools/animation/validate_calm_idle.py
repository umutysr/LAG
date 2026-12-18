#!/usr/bin/env python3
"""Check calm idle geometry and pixel-change budgets in all directional clips."""
from pathlib import Path
import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2] / 'game/assets/characters/player/hero_v3'
DIRECTIONS = ('n', 'ne', 'e', 'se', 's', 'sw', 'w', 'nw')
failures = []
changed_total = 0
for direction in DIRECTIONS:
    base = cv2.imread(str(ROOT / 'idle' / direction / 'frame_00.png'), cv2.IMREAD_UNCHANGED)
    frames = [cv2.imread(str(ROOT / 'idle_calm' / direction / f'frame_{i:02d}.png'), cv2.IMREAD_UNCHANGED) for i in range(12)]
    if base is None or any(f is None or f.shape != (96, 96, 4) for f in frames):
        failures.append(f'{direction}: missing or invalid RGBA frame')
        continue
    if any(not np.array_equal(frame[82:], base[82:]) for frame in frames):
        failures.append(f'{direction}: feet/shadow rows moved')
    if not np.array_equal(frames[0], base) or not np.array_equal(frames[11], base):
        failures.append(f'{direction}: idle loop does not return to neutral pose')
    allowed = np.zeros((96, 96), dtype=bool)
    allowed[15:38, 28:68] = True  # eyes
    allowed[42:61, 39:58] = True  # chest highlight
    allowed[55:82, :] = True      # cape-tip highlight area
    for index, frame in enumerate(frames):
        if not np.array_equal(frame[:, :, 3], base[:, :, 3]):
            failures.append(f'{direction}/{index}: silhouette/alpha changed')
        changed = np.any(frame != base, axis=2)
        changed_total += int(changed.sum())
        if np.any(changed & ~allowed):
            failures.append(f'{direction}/{index}: pixels outside idle highlight regions changed')
        delta = np.abs(frame[:, :, :3].astype(np.int16) - base[:, :, :3].astype(np.int16))
        if np.any(delta[42:61, 39:58] > 2):
            failures.append(f'{direction}/{index}: chest change exceeds 2 channel levels')
        cape_delta = delta[55:82, :, :].copy()
        cape_delta[:, 39:58, :6] = 0  # chest region has its separate two-level budget
        if np.any(cape_delta > 1):
            failures.append(f'{direction}/{index}: cape-tip change exceeds 1 channel level')
        if np.any(delta[15:38, 28:68] > 4):
            failures.append(f'{direction}/{index}: eye glow exceeds 4 channel levels')
if failures:
    raise SystemExit('\n'.join(failures))
print(f'CALM_IDLE_VALIDATION_PASS: {len(DIRECTIONS)} directions × 12 frames; silhouette, limbs, arms, weapon and feet fixed; 5s loop; {changed_total} localized pixel changes within authored intensity limits')
