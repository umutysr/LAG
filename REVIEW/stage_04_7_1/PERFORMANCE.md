# Stage 04.7.1 performance measurements

## Test environment

- Android 16 / API 36, ARM64 `Medium_Tablet`, read-only AVD used for QA.
- 900×1600 logical display (9:16), Godot 4.7.2, normal/high quality, 60 FPS cap.
- Renderer: `Android Emulator OpenGL ES Translator (Apple M2 Max)`, OpenGL ES 3.0.
- The app stayed in the foreground for more than 10 minutes. Three consecutive Android `screenrecord` captures covered 540 seconds of that run.

## Results

- Godot once-per-second FPS samples: 613. Startup included a 24 FPS sample; settled-menu p05/median/p95 were 60/60/60 FPS.
- `Performance.TIME_PROCESS` (GDScript process callback CPU time, not total GPU frame time): p50 2.76 ms, p95 6.68 ms, p99 12.63 ms, max 34.49 ms.
- Normal-menu draw calls: p50/p95 21, maximum 25. Texture memory: p50/p95 39,987,854 bytes, maximum 40,141,166 bytes.
- Android screen recording: segment A 180.002 s / 10,800 frames; B 179.991 s / 10,799 frames; C 179.991 s / 10,783 frames. Combined encoded rate was 59.97 fps. Video timestamp intervals were p50 16.645 ms, p95 17.634 ms, p99 18.267 ms, with a 104.233 ms maximum outlier.
- Android app process sampling during the captures: approximately 15% of one emulated CPU core; PSS stayed between 150,907 and 153,236 KB.
- Renderer/vendor were queried from Godot. The emulator does not expose a reliable GPU-utilization or GPU-time counter here; those metrics are unavailable. `screenrecord` frame cadence is kept separate from the engine FPS samples.
- The large `_master.png` plates and the square `hooded_reference.png` were excluded from the final APK. The runtime `dungeon_menu.png` remains packaged.

## Boundaries

- This is a performance measurement of the existing Stage 04.7 menu baseline, not approval of its art direction. The requested new composition is blocked because its vertical reference was not present.
- The 30 FPS / low-quality configuration was not included in this 10-minute run. A separate post-fix stability measurement is still outstanding.
- No physical Android device or cutout display was available. GPU utilization, thermal throttling and device-specific behavior were not measured.
