# Stage 04.7.1 audio test

- QA ran on the ARM64 Android 16 emulator with audio enabled. Android reported `STREAM_MUSIC` unmuted.
- AudioFlinger reported an active, unmuted 44.1 kHz app track, with zero underruns in the sampled status.
- The actual Android output was captured with scrcpy: `menu_audio_sample.wav` (10 seconds) and AAC audio in `intro_with_audio.mp4` / `animated_menu_45s.mp4`. The recordings are non-silent by signal-level analysis.
- Main theme and ambience assets load in the Android build. The death theme is configured for the memorial state.
- I could not subjectively listen to the captured output in this environment; perceived loudness, loop seam quality, and the death-theme transition are therefore not claimed as audibly verified.
