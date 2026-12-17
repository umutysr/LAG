# Varlık kökeni

| Varlık | Kaynak | İşlem |
|---|---|---|
| `hero_candidates.png` | Bu oturumda image generation ile üretildi | Üç adaylı konsept sayfası |
| `forgotten_dungeon.png` | Bu oturumda image generation ile üretildi | Dikey zindan konsepti ve oynanış arka planı |
| `dungeon_enemy_candidates.png` | Bu oturumda image generation ile üretildi | Hollow Rat, Fallen Guard ve Chain Wraith konseptleri |
| `wanderer_idle.png` | Kahraman konseptinin ortadaki tasarımı | Kırpım, arka plan anahtarlama, nearest 96×180'e ölçekleme; prototip tek karesi |
| İlk üç düşman PNG'si | Düşman konsept sayfası | Kırpım, %3 renk toleranslı arka plan temizleme ve nearest ölçekleme |
| `bone_crawler_lantern_cultist.png` | Şeffaf arka planlı image generation | İki sprite ayrılarak oran korunarak küçültüldü |
| `app_icon.png` | Özgün Gezgin konsepti | Yüz/üst gövde kırpımı, özgün çerçeve ve uygulama simgesi |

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
