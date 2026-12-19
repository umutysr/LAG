# Stage 04.7.1 audio test

- The QA AVD was relaunched without `-no-audio`; Android reported `STREAM_MUSIC` unmuted.
- While the main theme was running, AudioFlinger reported one active, unmuted 44.1 kHz app track, with zero underruns in the sampled status.
- Main and ambience players/assets load in the Android build. Main theme and ambience assets are available under `game/assets/audio/menu/`.
- Android's built-in `screenrecord` did not capture audio. The host had no system-output loopback device available for this emulator, so I could not listen to or record the app output. I do not claim subjective loudness, loop-seam or death-theme listening checks passed.
