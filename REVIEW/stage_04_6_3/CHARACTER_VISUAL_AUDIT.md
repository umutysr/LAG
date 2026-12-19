# Stage 04.6.3 — Character visual audit

## Test setup

- The runtime review used the production `main.tscn` inside the debug QA wrapper on Pixel_10_Pro (Android API 37), 1280×2856 emulator display, Godot viewport 480×1071, identical portrait orientation and zoom.
- The four MP4 files in this folder were captured by Android `screenrecord` and pulled from the emulator. Their encoded 720×1280 H.264 streams were verified with `ffprobe`.
- `live_anatomical_reference.png` is a test-only crop from the live idle/walk/run recording, with horizontal anatomical guide lines drawn over the recorded frames. Top cyan = hood crown, gold = shoulder line, violet = waist, green = planted feet. These guides are not in the game or APK.

## Runtime and source measurements

| Reference | Measured value | Source |
|---|---:|---|
| Atlas frame canvas | 96×96 px | `hero_animation_controller.gd` atlas regions |
| Sprite scale | 1.10× on both axes | `main.gd`, `_build_player()` |
| Feet/root anchor | (48, 92) px | `hero_visual_profile.gd` |
| Head anchor | (48, 18) px | `hero_visual_profile.gd` |
| Chest / waist anchors | (48, 39) / (48, 54) px | `hero_visual_profile.gd` |
| Foot attachment anchors | (39, 87) / (57, 87) px | `hero_visual_profile.gd` |

Idle-calm, walk and run atlases are each 1152×768 px: eight direction rows and twelve 96×96 frames per direction. Runtime `AtlasTexture.region` values are fixed at those 96×96 cells. The player root and ground shadow stay attached to the feet/root anchor; the sprite and equipment attachment use the same fixed scale.

I inspected the live idle→walk→idle and idle→run→idle sequences and compared the hood, shoulder, waist and foot guide lines in `live_anatomical_reference.png`. Hood/torso placement and the planted-foot baseline stay aligned. Walk/run silhouettes widen when the cloak spreads and shorten while the body leans; this is authored pose change, not a sprite scale or pivot change. Per-frame alpha bounding boxes are not used as anatomy measurements because they include the moving cloak and would incorrectly normalize natural poses.

The approved Hero V3 artwork and atlas frames were retained. No per-frame scale normalization or design change was introduced. The attack, cast, hit and death clips remain 96×96 authored frames and share the same feet/root anchor; the existing visual regression checks their 8-direction frame coverage.

## Findings

- No frame changes `AnimatedSprite2D.scale`; it remains 1.10× across idle, walk, run and action clips.
- Camera follow did not add a movement completion jump. Android tap tests finished at the exact cell center, and the shadow stayed on the floor while the camera tracked the player.
- The red cloak expands during run and turns, while the hood/head remains aligned to its authored pose. That silhouette change is retained as natural cloth motion.
- Separate dodge atlas creation remains deferred as requested.
