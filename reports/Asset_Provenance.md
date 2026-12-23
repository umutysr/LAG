# Varlık kökeni

| Varlık | Kaynak | İşlem |
|---|---|---|
| `hero_candidates.png` | Bu oturumda image generation ile üretildi | Üç adaylı konsept sayfası |
| `forgotten_dungeon.png` | Bu oturumda image generation ile üretildi | Dikey zindan konsepti ve oynanış arka planı |
| `dungeon_enemy_candidates.png` | Bu oturumda image generation ile üretildi | Hollow Rat, Fallen Guard ve Chain Wraith konseptleri |
| `wanderer_idle.png` | Kahraman konseptinin ortadaki tasarımı | Kırpım, arka plan anahtarlama, nearest 96×180'e ölçekleme; prototip tek karesi |
| İlk üç düşman PNG'si | Düşman konsept sayfası | Kırpım, %3 renk toleranslı arka plan temizleme ve nearest ölçekleme |
| `bone_crawler_lantern_cultist.png` | Şeffaf arka planlı image generation | İki sprite ayrılarak oran korunarak küçültüldü |
| `app_icon.png` | Kullanıcının 04.7 görevinde sağladığı kapüşonlu karakter referansı | Kare kırpım ve adaptive icon katmanları türetildi |

Konseptler elle katmanlanmış animasyon dosyaları değildir; üretilen görsellerin oyunda kullanımı ve türetimleri kaydedilmiştir.
| `rare_sword_benchmark.png` | OpenAI image generation, özgün 3 silah konsept sayfası | Üç ayrı hücre kırpımı, şeffaf 64×64 nearest icon; küçük ölçekte görsel incelendi |
| `equipment_archetype_sheet.png` | OpenAI image generation, 9 özgün ekipman ızgarası | 3 yay, 3 büyü odağı, 3 suikastçı silahı ayrı hücrelere kırpıldı; 64×64 nearest icon ve temas sayfası |
| `previews/inventory/main_inventory.png` | Pixel_10_Pro_XL API 37 Android emülatör ekran yakalaması | Gerçek APK arayüzü; boş ekipman/25 boş slot durumu |
| `previews/gameplay/equipment_revision_run.png` | Pixel_10_Pro_XL API 37 Android emülatör ekran yakalaması | Gerçek oynanış karesi |
| `previews/gameplay/LAG_Equipment_Revision.mp4` | Pixel_10_Pro_XL API 37 Android `screenrecord` | 6,08 saniyelik gerçek oyun ekranı; kodlanmış 720×1280 yedek çözünürlük |

| `art_source/hero/reference/hero_master.png` | Kullanıcının bu görevde sağladığı resmi referans | Orijinal PNG aynen saklandı; gameplay sprite olarak doğrudan kullanılmadı |
| `art_source/hero/generated/*_pose_sheet.png` | Bu oturumda image generation ile özgün poz çizimleri | 12 pozlu yön/aksiyon sayfaları; image reference palet ve kimlik standardı |
| `game/assets/characters/player/hero_v3/` | Yukarıdaki özgün poz sayfaları | Pillow ile alpha kırpım, ortak 96×96 frame, feet pivot ve sprite atlası; Godot AnimatedSprite2D gerçek runtime |
| `REVIEW/stage_04/*.gif` | Runtime `hero_v3` frame PNG'leri | GIF önizleme; frame art aynen production kaynaklarından |
| `game/assets/icons/hooded_reference.png` | Kullanıcının 04.7 görevinde sağladığı uygulama ikonu referansı | Orijinal PNG saklandı; kare ikon ve adaptive katmanlar türetildi |
| `game/assets/menu/dungeon_master.png` | 04.7 için image generation; sağlanan ikon yalnız kimlik/palet referansı | Yeni dikey hapishane sahnesi; kaynak master korunuyor |
| `game/assets/menu/dungeon_death_master.png` | 04.7 için image edit; aynı üretilen zindan sahnesi | Kahraman kaldırıldı, basamaklarda pelerinli ölüm varyantı üretildi |
| `game/assets/menu/dungeon_menu.png`, `dungeon_death.png` | Yukarıdaki iki kaynak master | 384×576'e downsample, 72 renkli palette quantization, nearest upsample 768×1152 |
| `game/assets/audio/menu/main_theme.ogg` | Kullanıcının sağladığı `/Users/umutyasar/Downloads/LAG_Echoes.ogg` | Menü açılışında tek müzik kaynağı olarak aynen kullanıldı; yeniden sentezlenmedi |
| `game/assets/audio/menu/main_theme_sample.ogg` | `tools/audio/build_menu_audio.py` içinde özgün deterministik nota ve sentez düzeni | Eski 24 saniyelik örnek; menüde çalınmıyor |
| `game/assets/audio/menu/*_*.ogg` atmosfer sesleri | `tools/audio/build_menu_audio.py` içinde procedural ses sentezi | Meşale, zincir, damla, rüzgâr, uzak çığlık; sample/kayıt kullanılmadı |

| `art_source/references/stage_05/LAG_05/*.png` | Stage 05 için kullanıcı tarafından sağlanan altı kat/boss sanat referansı | Orijinal PNG’ler ayrı ayrı korunuyor; runtime arka planı olarak kullanılmıyor |
| `art_source/produced/stage_05/*_atlas_master.png` | Stage 05 temalarına özel OpenAI image generation ile üretilen bağımsız atlas masterları | Tematik hücrelere bölünüp `game/assets/environments/dungeon/stage05/` altına çıkarıldı; `asset_manifest.json` ile referans ve çıktı izleniyor |
| `game/assets/abilities/icons/*.svg`, `game/assets/ui/icons/*.svg` | Bu oturumda özgün SVG çizimleri | 40 aktif beceri kimliği, iksir/envanter/saldırı paneli ikonları |

| `game/assets/enemies/lag_run_bosses.png` | `LAG_Run.zip` → `data/boss.png` | Six distinct boss portraits cropped at runtime into a 3×2 `AtlasTexture`; source dimensions and alpha retained |
| `game/scripts/vault/slate.png`, `props.png` | `LAG_Run.zip` → `crypt/slate.png`, `crypt/props.png` | Package tile and prop sheets used by the procedural vault painter |
| `game/scripts/vault/{layout,skin,contact,bridge}.gd` | `LAG_Run.zip` → `crypt/` | Deterministic layout and render source integrated into the existing floor/game state bridge |
| `game/assets/items/lag_run/gear*.svg` | LAG equipment identity catalog + deterministic local SVG generation | 188 ID-specific silhouettes, heraldic notches, rune details and palettes; reviewed as a generated contact sheet; 12 previously approved item icons retained |
