# Stage 04.7 asset manifest

| Asset | Runtime use | Source / processing | Rights and technical notes |
|---|---|---|---|
| `game/assets/icons/hooded_reference.png` | Archived user icon reference | Supplied by the project owner | User supplied; external ownership terms were not provided. |
| `game/assets/ui/app_icon.png` | Godot and Android base launcher icon | Exact user-provided image resized to 512×512 | No design changes; cyan eyes and gold halo retained. |
| `game/assets/icons/adaptive_foreground.png` | Android adaptive foreground and themed icon mask | Teal background matte, inset and alpha edge normalization in `tools/stage_04_7_assets.py` | 432×432 RGBA; verified in exported APK resource set. |
| `game/assets/icons/adaptive_background.png` | Android adaptive background | Original solid deep teal | 432×432 RGB. |
| `game/assets/icons/adaptive_monochrome.png` | Android themed monochrome layer | Alpha silhouette derived from the foreground | 432×432 RGBA. |
| `game/assets/menu/dungeon_master.png` | Source menu artwork | Generated for this task with the supplied icon as identity/palette reference | 1024×1536, one composite environment plate. |
| `game/assets/menu/dungeon_menu.png` | Live menu background | Downsampled to a 384×576 color-quantized pixel-cluster image and nearest-upscaled to 768×1152 | No collision or UI is baked in. The architecture/hero/torch are one plate. |
| `game/assets/menu/dungeon_death_master.png` | Source memorial artwork | Generated edit preserving the dungeon scene, removing the hero and leaving a discarded cloak | 1024×1536, one composite environment plate. |
| `game/assets/menu/dungeon_death.png` | Live death/menu background | Same deterministic pixel-cluster pipeline as the living scene | 768×1152. |
| `game/assets/menu/intro_eyes.png` | First-launch cyan-eye reveal | Cyan pixels isolated from the supplied icon reference | RGBA transparent crop. |
| `game/assets/fonts/Cinzel.ttf` | L.A.G. display title | Google Fonts, Cinzel Project Authors | SIL Open Font License 1.1; copy at `OFL-Cinzel.txt`. |
| `game/assets/fonts/NotoSerif.ttf` | Turkish-capable menu/UI font | Google Fonts, Noto Serif Project Authors | SIL Open Font License 1.1; copy at `OFL-NotoSerif.txt`; includes Turkish dotted/dotless I, Ğ/ğ and Ş/ş. |
| `game/assets/audio/menu/main_theme.ogg` | Original looping menu score | Synthesized offline by `tools/audio/build_menu_audio.py` | 22.05 kHz stereo Vorbis, 142.22 s; no sampled or third-party musical content. |
| `game/assets/audio/menu/main_theme_motif.json` | Reusable authored theme motif | Base tempo, D-minor chord roots/voicings and melody are the renderer's source data | JSON source used by the generator, saved separately for future story/awakening cues. |
| `game/assets/audio/menu/death_theme.ogg` | Quieter, lower memorial variation of the same melody | Same deterministic source composition transposed down a perfect fourth | 142.22 s; looped in the memorial state. |
| `game/assets/audio/menu/menu_ambience.ogg` | Low continuous dungeon bed | Existing project-generated dungeon ambience encoded to Vorbis | 30 s, looped by Godot. See `reports/Asset_Provenance.md`. |
| `game/assets/audio/menu/{torch_crackle,chain_sway,water_drip,wind,far_cry}.ogg` | Irregular, independent menu cues | Original procedural synthesis by `tools/audio/build_menu_audio.py` | No external samples; separately mixed on the Ambience bus. |

Image source masters are retained in the project for reproducibility. See `AUDIO_LICENSES.md` for the full audio rights record.
