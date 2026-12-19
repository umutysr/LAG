# Stage 04.7.1 test results and blockers

## Reference check — blocking

The vertical main-menu reference described in the request was not attached or present in the workspace. The only available clipboard file was a 1254×1254 square hooded-character image from the earlier icon task. It is not the vertical menu reference, so it was not copied to `art_source/references/main_menu_reference.png` and was not used to create a replacement composition.

`main_menu_android.png` and `aspect_ratio_comparison.png` are actual Android captures of the old Stage 04.7 baseline for comparison/layout checks only. They are explicitly not the requested art-direction result. A reference-vs-actual acceptance comparison cannot be made without the vertical reference. No final menu, death-menu or cloak-animation evidence is claimed.

## Completed checks

- Full `./test.sh` gameplay regressions passed, including smoke, tap navigation, 900/900 grid centers, animation coverage, hero visuals, dungeon generation, persistent population, combat, turn scheduling and idle.
- Android 16 ARM64 host-GPU AVD rendered at 9:16, 9:19.5 and 9:20. Screenshot dimensions were 900×1600, 900×1950 and 900×2000. The old menu content stayed on-screen; this does not verify hardware cutout insets.
- Clean QA package data was used on the read-only `emulator-5556`; `emulator-5554` was not cleared, updated or played during QA.
- APK verifies with Android signature schemes v2 and v3. Archive inspection confirmed the master plates and square reference source are absent from the final package.
- The earlier Android interaction run exposed looping menu tweens surviving `_clear_modal()` and an intro timer/tween race. Both have been fixed in source: menu motion tweens are killed when the menu is cleared; intro completion now uses one callback, and tapping cancels its reveal tween.

## Not verified

- A vertical reference-based redesign, exact requested reference assets, and side-by-side art review.
- Death-to-memorial, cloak remaining on the floor, or the full gameplay-to-menu/death route.
- Audio-slider, quality and FPS-option values were not changed/restarted end-to-end. The “Açılışı geç” toggle was changed and remained enabled after force-stop/relaunch.
- Living-run Continue was tapped after relaunch; the QA save resumed as `Gezgin`, floor 1, with 100 health.
- Low-quality 30 FPS stability, a recorded intro with audio, or subjective audio playback.

The APK and code are a partial recovery build. Stage 04.7.1 is not accepted as complete while the vertical reference and required visual evidence are absent.
