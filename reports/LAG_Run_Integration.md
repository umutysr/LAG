# LAG_Run integration

## Source and design

The supplied `LAG_Run.zip` was unpacked to `/tmp/LAG_Run/LAG_Run`; its `INTEGRATION.md` was read in full. The supplied Godot implementation is integrated through `game/scripts/vault/` and is used for newly generated runs. Existing version 2 saves stay on their compatibility path. The approved main menu, hero presentation, music, and save migration remain in place.

The integration covers 35 floors, six boss identities and attack patterns, story entries and the floor 35 ending, active and passive abilities, equipment definitions, unique inventory icons, and individual world weapon sprites. Enemy motion, telegraph, contact, recovery, and death effects vary by identity.

## Verification

- `./test.sh`: passed under Godot 4.7.2, including deterministic generation, persistence, ability, combat, boss, reward, and exit-lock tests. Some headless processes print ObjectDB/resource cleanup warnings after successful test completion.
- Android 17 `Pixel_10_Pro` AVD: final build launched; main menu, legacy save continuation, floor 1, pause/story archive, and gameplay were inspected from emulator screenshots. A gameplay recording was captured at 720×1600 and approximately 60 fps.
- APK signature: verified with Android `apksigner` using v2 and v3. Certificate SHA-256: `746d89003ef81b87726855a6743b228d44dfb01ff73dfcf693a066ccc982a969`.
- The final APK was measured across 11 samples through the 600-second mark while the legacy save was open in gameplay. PSS was 198.0 MB at the 60-second sample and 195.56–195.59 MB at 120–600 seconds; PID and AVD stayed present. The initial 0-second sample was 112.3 MB during startup. The CSV is at `REVIEW/stage_05_2/lagrun_android_stability.csv`.

## Limits

Android testing covers the starting floor and old-save compatibility. A sequential Android playthrough of all 35 floors and boss fights was not performed; the floor and boss matrix was verified by headless tests. The original emulator app data was restored from `/tmp/lagrun_android_preserve/app-data-before.tar` and verified at floor 1, vault version 2, schema 3.
