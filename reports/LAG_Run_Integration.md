# LAG_Run integration

## Source and design

The supplied `LAG_Run.zip` was unpacked to `/tmp/LAG_Run/LAG_Run`; its `INTEGRATION.md` was read in full. The supplied Godot implementation is integrated through `game/scripts/vault/` and is used for newly generated runs. Existing version 2 saves stay on their compatibility path. The approved main menu, hero presentation, music, and save migration remain in place.

The integration covers 35 floors, six boss identities and attack patterns, story entries and the floor 35 ending, active and passive abilities, equipment definitions, unique inventory icons, and individual world weapon sprites. Enemy motion, telegraph, contact, recovery, and death effects vary by identity.

## Verification

- `./test.sh`: passed under Godot 4.7.2, including deterministic generation, persistence, ability, combat, boss, reward, and exit-lock tests. Some headless processes print ObjectDB/resource cleanup warnings after successful test completion.
- Android 17 `Pixel_10_Pro` AVD: final build launched; main menu, legacy save continuation, floor 1, pause/story archive, and gameplay were inspected from emulator screenshots. A gameplay recording was captured at 720×1600 and approximately 60 fps.
- APK signature: verified with Android `apksigner` using v2 and v3. Certificate SHA-256: `746d89003ef81b87726855a6743b228d44dfb01ff73dfcf693a066ccc982a969`.
- A 10-minute run on the build before the Android skill-tree layout correction completed at 600 seconds: PSS was 191.7–196.1 MB from 60–600 seconds, ending at 195.6 MB. That is not the final APK measurement. The final APK run has just started and should be reported only after its own 600-second sample completes.

## Limits

Android testing covers the starting floor and old-save compatibility. A sequential Android playthrough of all 35 floors and boss fights was not performed; the floor and boss matrix was verified by headless tests. The original emulator app data backup is at `/tmp/lagrun_android_preserve/app-data-before.tar` and must be restored after QA.
