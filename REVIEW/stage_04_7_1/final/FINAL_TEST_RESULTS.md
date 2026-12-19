# Stage 04.7.1 Final QA

## Build and device

- Godot 4.7.2, Android 16 ARM64 emulator, Apple M2 Max host GPU through the Android Emulator OpenGL ES 3 translator.
- Built `LAG_04_7_1_FinalMenu.apk`; installed and launched it from the final signed APK.
- APK signature verification passed for APK Signature Scheme v2 and v3. Current APK SHA-256: `4d57ed2110b358fd63e590cb2bd1498594c115362d264763f35ff12f86dce886`.

## Implemented and exercised

- Continue now locks input, fades fully to black over 0.5 seconds, loads the living save under black, and fades into the game over 0.5 seconds. New Game remains on its separate awakening transition.
- New Game uses a separate dark transition, breath and ambient cues, and a first-room wake reveal. Character naming remains deferred.
- Foreground chain cutouts are separated from the menu artwork and use independent, phase-offset swing tweens. The primary button has additional engraved metal lines and edge highlights; lower dividers are thinner.
- The generated map bake uses 12 pixels per tile (drawn at the existing 32 world pixels per tile) and deduplicates wall texture blits. Navigation grid initialization bulk-fills blocked cells.
- Android settings were exercised: low graphics and 30 FPS were written to `lag_profile.json` and survived opening and closing Settings. The screen capture stream reports 30 FPS in this mode.

## Regression results

`./test.sh` passed the animation asset and calm-idle checks, smoke, tap navigation, 8-direction grid/900 center checks, animation coverage, hero visuals, 1,000-seed dungeon generation, persistent population, combat, turn scheduling, and idle-animation checks. The turn-system test reports two ObjectDB/resource cleanup warnings at test shutdown after its PASS result.

After the final map-bake resolution change, the grid test again passed (900/900 centers) and dungeon generation passed all 1,000 deterministic seeds. Godot editor parsing/export completed without script errors.

A QA-only Android run used a real adjacent enemy attack to cause death, then recorded the death screen and return to the memorial menu. The dead run was not offered as Continue. The normal final APK was separately installed and launched on the emulator.

## Captures

The remaining MP4s are direct Android emulator recordings: `new_game_awakening.mp4` and `animated_chains.mp4` were captured with the persisted 30 FPS setting and include Opus audio. `actual_death_to_menu.mp4` records the QA combat death and memorial transition. `final_menu.png` is a device screenshot from the earlier final APK.

## Continue fade verification (2026-12-20)

- Godot editor/import scan completed without script errors. The stair animation atlas, source sheets, frame test, and Continue-specific recording have been removed.
- Exported and signed `game/builds/android/LAG_04_7_1_FinalMenu.apk`; `apksigner verify` passed v2 and v3. Installed over the existing Android QA installation without clearing app data.
- On the Android 16 ARM64 emulator (900×1600, OpenGL ES compatibility renderer), launched the app, verified the living-save Continue option, and exercised Continue through to the game. Continue now uses a 0.5-second fade-out, loads the living save while black, and uses a 0.5-second fade-in. The existing save was preserved.
- Device log review found no Godot script/parse errors. The emulator has audio backend I/O warnings; sound quality was not part of this transition verification.

## Measurement limits

The emulator's Surface/GPU timing is not a reliable Godot engine frame-time measurement here: `dumpsys gfxinfo` reported only a small set of SurfaceView frames and repeated 4,950 ms GPU-query timeouts. The screen recorder also omits repeated static frames, so some video H.264 durations are shorter than their audio tracks. The new-game capture includes the real fade and gameplay reveal, but its audio/video tail is not frame-continuous. I therefore do not claim a measured 10-minute, P95/P99 engine-FPS result or complete audio/video synchronization certification from this emulator run. No physical Android handset was available.
