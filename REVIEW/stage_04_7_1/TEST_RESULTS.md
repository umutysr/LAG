# Stage 04.7.1 Android test results

Updated 2026-12-19 after `main_menu_reference.png` was found and used.

## Reference and art

- Source is `art_source/references/main_menu_reference.png` (992×1586). Android result was reviewed side by side in `reference_vs_actual.png`.
- Actual Android menu captures: `main_menu_android.png`; aspect captures: `aspect_9_19_5.png`, `aspect_9_20.png`, and `aspect_ratio_comparison.png`.
- `animated_menu_45s.mp4` is a 45-second live Android capture with app output AAC audio recorded through scrcpy (about 39.8 captured frames/s). `animated_cloak.mp4` is a crop of the live capture. The separate 10-minute Android `screenrecord` run used for engine-performance measurement encoded at 59.97 fps, without audio. `intro_with_audio.mp4` captures the real app intro and menu with audio; `menu_audio_sample.wav` is a separate Android output capture. Audio presence was verified technically; I could not subjectively listen to it.
- The runtime scene displays the logo/background plate, a separate transparent character mesh with left-cape vertex motion, layered drifting mist, animated torch glow and sparks, sparse cell-light shimmer, dust, and water rings. Reduced-motion and quality settings govern those effects.

## Automated regressions

`./test.sh` passed after the menu changes:

- Animation asset and calm-idle validators.
- Gameplay smoke test and tap navigation.
- 8-way pathing and 900/900 tile-center checks.
- Animation coverage, hero visuals and idle.
- Dungeon generation, persistent population, combat, and turn-system checks.

The turn-system test printed existing Godot object/resource cleanup warnings at process exit; its assertions passed.

## Android QA

- Android 16 / API 36, ARM64 `Medium_Tablet`, host GPU renderer `Android Emulator OpenGL ES Translator (Apple M2 Max)`, GLES 3.0.
- QA ran on read-only `emulator-5556`. Its package data was cleared for the clean-start check. `emulator-5554` and its user data were not touched.
- Cold starts at 9:16 (900×1600), 9:19.5 (900×1950), and 9:20 (900×2000) kept the hero on the ledge and menu controls visible.
- Clean start showed New Game. New Game opened a `Gezgin` character on floor 1; returning to the title showed Continue. The settings screen and archive opened from their individual buttons.
- The reduced-motion setting remained enabled after force-stop and relaunch. The QA archive displayed only the isolated QA run values.
- The staged APK verified with Android signing schemes v2 and v3 and installed/launched on the ARM64 emulator.
- The live cape capture showed a measurable pixel-region change across frames four seconds apart while the body/feet remained visually fixed.
- A 10-minute menu soak completed on the read-only QA AVD; measurements and capture cadence are in `PERFORMANCE.md`.

## Remaining limits

- The chain artwork remains a static background layer; separate chain-link sway is not implemented.
- A synthetic isolated QA save was used to inspect the death menu. The final pelt placement was adjusted toward the lower-left stairs to avoid obscuring the primary menu control; the death-state image is only a rendering check, not a gameplay death-transition test.
- Chains remain part of the static background plate; separate chain-link sway has not been added. A physical Android device, true display-cutout hardware, and the full gameplay death transition were not tested.
- Physical Android hardware, display cutouts, and device-specific thermal/GPU utilization were not tested.
