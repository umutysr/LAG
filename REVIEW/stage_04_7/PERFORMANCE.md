# Stage 04.7 performance notes

- Title boot is a separate scene and skips creation of the 100×100 gameplay map. The dungeon scene is initialized only when a run starts or resumes.
- Menu environment motion uses bounded shader passes for cloak, mist and water, plus a capped CPU dust layer. Low quality reduces particle count; reduced motion disables menu motion.
- Audio uses independent music, effects and ambience buses. App pause suspends menu effects and streams; gameplay objects are released when returning to the title scene.
- Android APK size: 65.7 MiB (68,824,889 bytes). The generated source plates and audio assets account for much of this footprint.
- A sustained 10-minute Android frame-time/memory capture was not completed. After simplifying the full-screen shaders, Android `screenrecord` still captured only 13 frames in 5.65 seconds for the interaction clip, and 155 frames in 18.22 seconds for one menu clip. Those rates are far below target. No 60 FPS or low-quality 30 FPS claim is made; menu rendering needs more work before release.
- Validation device: Android 16 emulator, 900×1600 override, 420 dpi. Other portrait ratios and physical devices remain unmeasured.
