# Stage 04.6.3 — Android test results

## Device and build

- Emulator: Pixel_10_Pro, Android API 37, 1280×2856, software GLES through the emulator's host OpenGL backend.
- Engine: Godot 4.7.2.
- Gameplay tests ran in the production `main.tscn` in a debug-only QA wrapper. All movement/attack taps below were injected with `adb shell input tap`; videos came from `adb shell screenrecord`.
- Final production-scene APK: `game/builds/android/LAG_04_6_3_FinalMovement.apk` (59,673,762 bytes; SHA-256 `f518c8027db4b4641373e561dcf159115146d9a7e8da7405041a60fece635426`). APK Signature Scheme v2/v3 verified. The APK was installed, opened to the start screen, then entered into the playable game by an Android tap; no fatal, ANR or script error was found.

## Results

| Test | Result | Evidence |
|---|---:|---|
| Walk to a tile from 9 tap locations on 100 walkable tiles | **900/900 PASS**; center error 0.000 px; repeated same-tile taps consumed no extra turn | `TILE_CENTER_TESTS.csv` |
| Physical tap movement in 8 directions | **8/8 PASS**; one neighbor and one turn per tap; center error 0.000 px | `ANDROID_EIGHT_DIRECTION_TAPS.csv` |
| Real Android attacks in 8 directions | **8/8 PASS**; 8 damage registered per hit | `ANDROID_EIGHT_DIRECTION_ATTACKS.csv` |
| Eight-direction dash/escape | **8/8 PASS**; each action moved in the requested direction and finished centered | `ANDROID_EIGHT_DIRECTION_DASHES.csv` |
| Bow and staff diagonal attacks | **2/2 PASS**; target at 128 Chebyshev px, within bow 320 px and staff 224 px profiles | `ANDROID_DIAGONAL_RANGED_COMBAT.csv` |
| Diagonal attack through a wall corner | **PASS**; LOS false and `can_attack` false | QA runtime check after `select_enemy_through_wall` setup |
| Straight 20-cell movement | **PASS**; A* returned 20 steps, 20 turns, 0.000 px center error | `ANDROID_LONG_MOTION.csv` |
| Diagonal 20-cell movement | **PASS**; A* returned 20 steps, 20 turns, 0.000 px center error | `ANDROID_LONG_MOTION.csv` |
| Obstacle wall with one valid gap | **PASS**; A* used an 18-step detour and finished centered | `ANDROID_LONG_MOTION.csv` |
| Approach and retreat around a test enemy | **PASS**; approach used 2 steps; retreat increased Chebyshev distance and used 18 steps | `ANDROID_LONG_MOTION.csv` |

## Live screen recordings

Each file is a direct Android emulator screen recording, not a still image converted into a video.

| File | Duration | Recorded scenario |
|---|---:|---|
| `live_idle_walk_run.mp4` | 24.5 s | Live idle, movement, dash/run and return to idle |
| `live_eight_direction.mp4` | 34.7 s | Eight physical direction taps with camera follow |
| `live_diagonal_combat.mp4` | 30.0 s | Eight real Android attacks, including diagonal directions |
| `live_movement_comparison.mp4` | 52.1 s | 20-cell straight and diagonal routes, obstacle detour, enemy approach and retreat |

## Regressions

`./test.sh` completed successfully. Reported passes included smoke/combat input, tap navigation, Stage 04.6.2 8-direction grid and 900 motor-coordinate checks, hero visual/runtime animation coverage, dungeon generation/connectivity, combat range/LOS/projectile timing, persistent population and turn scheduling. Some existing headless tests print ObjectDB/resource-in-use cleanup warnings after their pass result; no test failure was reported.
