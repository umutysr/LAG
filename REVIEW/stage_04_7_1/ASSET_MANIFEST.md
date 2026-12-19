# Stage 04.7.1 menu asset manifest

| Asset | Role | Notes |
|---|---|---|
| `art_source/references/main_menu_reference.png` | Source reference | User-provided vertical artwork, 992×1586. Kept unchanged. |
| `art_source/processed/main_menu_background_master.png` | Clean scene plate | Retains the reference logo, dungeon, torch, chains, stairs and lighting; character and lower menu graphics are removed for live scene layering. Excluded from the APK. |
| `game/assets/menu/dungeon_menu.png` | Runtime title plate | Resized/imported copy of the clean scene plate. |
| `art_source/processed/menu_hero_cutout_master.png` | Character source master | Transparent back-view character and red/gold cloak cutout. Excluded from the APK. |
| `game/assets/menu/menu_hero.png` | Runtime character | Alpha cutout, drawn on a 28×34 subdivided mesh; vertex shader moves the left cape while holding the torso/feet. |
| `art_source/processed/fallen_cloak_final.png` / `game/assets/menu/fallen_cloak.png` | Memorial cloth layer | Cloak-only crop used in the existing death/memorial scene. |
| `game/assets/menu/menu_fog.png` | Runtime mist | Existing low-resolution fog layer, independently drifted at two depths. |
| `game/assets/audio/menu/*` | Music and ambience | Existing project-authored music and environmental tracks; runtime tracks remain separate. See `../stage_04_7/AUDIO_LICENSES.md`. |

`game/export_presets.cfg` excludes `*_master.png` source plates from Android export.
