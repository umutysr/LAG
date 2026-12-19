# Stage 04.7 Android test results

## Environment

- Godot 4.7.2 Android export, package `com.umutyasar.lag`, label `L.A.G.`.
- Android 16 (API 36) emulator, Medium Tablet profile, UI override 900×1600 at 420 dpi (9:16).
- The emulator was started with its audio backend disabled. Audio playback could not be listened to on-device in this run.
- The APK is debug-key signed; `apksigner verify` passed v2 and v3 signature checks.

## Observed

- Fresh install launched into the title scene; the intro displayed and the app could be interacted with. An Android screen recording of the launch is `intro_animation.mp4`.
- The main menu, settings, and archive screens rendered. The UI and text were legible at 900×1600. Screenshots are included.
- The first-launch title scene avoids building the gameplay dungeon before starting or continuing a run. The real Android screenshots confirm that title, settings, archive and character-name creation screens can render.
- The installed build reports application label `L.A.G.` and includes standard/adaptive icon resources. Icon silhouettes were checked in a generated mask montage; the launcher mask itself was not exercised on a physical launcher.
- Existing emulator `emulator-5554` contained a live game save before installation. Its save file SHA-256 remained `6d289563f997b53ce25174dc1f870b7c9af8891a28bc7ac246bb8ee3f932e04f` after installing the update.

## Not verified in this run

- New character creation submission, overwrite confirmation/cancel, Continue gameplay, death-to-memorial, and app process restart with each setting were not end-to-end tested.
- 9:19.5 and 9:20 ratios, 10-minute menu performance, and physical-device behavior were not tested.
- Haptic output and audible playback were not verifiable because this emulator used `-no-audio`; generated OGG assets were decoded during build.
- `animated_main_menu.mp4` concatenates three Android `screenrecord` captures to exceed 45 seconds. The resulting captures contain severe frame drops and do not qualify as smooth animation evidence. `menu_interactions.mp4` is also a direct Android recording but has severe frame drops.

The test suite's gameplay regression checks run independently through `./test.sh`; the recorded pass lines and final suite status should be read alongside this report. Menu performance is a blocker and the acceptance checklist is incomplete.

Final `./test.sh` completed successfully after the shader simplification: animation assets, idle, smoke, tap navigation, 900 grid centers, animation coverage, hero visuals, dungeon generation, persistent population, combat, turn scheduling and idle checks all passed. The headless gameplay shutdown emitted existing ObjectDB/resource cleanup warnings in an earlier standalone smoke run.
