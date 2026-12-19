# Audio licenses and provenance

## Original menu theme

`main_theme.ogg` is an original 142.22-second composition produced by `tools/audio/build_menu_audio.py`. The score uses authored D-minor chord changes, a sparse upper melody, sustained cello-like and pad voices, struck-string piano tones, a low atmospheric bed and a short stereo room. The source uses mathematical oscillators, deterministic envelopes and a local delay mix; it uses no MIDI library, soundfont, sampled recording, external service, or third-party melody. Its source script is included in the repository. The OGG stream is configured for looping; a 24-second listening excerpt is included as `main_theme_sample.ogg`. `death_theme.ogg` uses the same authored motif and harmony a perfect fourth lower for the memorial state.

The reusable source motif is kept separately at `main_theme_motif.json` (tempo, D-minor chord roots and voicings, melody MIDI notes/rests and bar count). The renderer reads that JSON directly.

## Menu atmosphere

- `menu_ambience.ogg` is the project's earlier generated Forgotten Dungeon ambience loop, encoded for menu playback. `reports/Asset_Provenance.md` documents it as an internally generated asset.
- `torch_crackle.ogg`, `chain_sway.ogg`, `water_drip.ogg`, `wind.ogg` and `far_cry.ogg` are new procedural effects made by the included builder. The cues are scheduled independently with randomized intervals and mixed on the ambience bus. They contain no recordings or external samples.
- `menu_ambience.ogg` and the five cue samples are copied into this review folder for listening.

## Third-party material

No third-party music or sound recording is included. The L.A.G. icon art came from the user-provided attachment; ownership/license terms for that reference were not supplied, so this report makes no independent rights claim for the image. Font files are not audio, and their SIL OFL 1.1 licenses are bundled under `game/assets/fonts/`.
