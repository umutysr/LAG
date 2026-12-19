# Stage 04.8.1 — Doğrulama özeti

## Ortam ve veri güvenliği

- Godot 4.7.2, Android ARM64 emülatörü, 900×1600 dikey ekran.
- QA uygulaması ayrı `com.umutyasar.lag.stage046qa` paket kimliğiyle kuruldu; üretim `com.umutyasar.lag` uygulaması ve mevcut kullanıcı kaydı açılmadı veya temizlenmedi.
- Görseller doğrudan Android `screencap`, video ise Android `screenrecord` çıktısından alındı. Video yalnızca H.264 ile yeniden kodlandı; kareler üretilmedi veya birleştirilmedi.

## Testler

- 10 dakikalık Godot FPS ve kare zamanı ölçümü tamamlandı. Özet `performance/PERFORMANCE.md`; örnek başına ham telemetri `performance/GODOT_RUNTIME_METRICS.csv` ve `performance/GODOT_FRAME_TIMES.csv`.
- Sekiz gerçek Android oyun görünümü alındı: küçük/normal/büyük odalar, dar/geniş koridorlar, düşmanlı/eşyalı/merdivenli odalar.
- Aynı sahnede 9, 10 ve 11 yatay karo ayarları kaydedildi. Kamera değerleri `ZOOM_SCENE_METADATA.csv` içinde.
- Idle, walk ve attack sprite kareleri canlı oyundan kaydedildi; ölçüm ve sınırlamaları `CHARACTER_SCALE.md` içinde.
- 70 saniyelik kesintisiz Android ekran kaydı: `gameplay_explore_combat_loot_65s.mp4`. QA telemetrisi 38 gerçek Android dokunuşu, 4’ten 43’e tur ilerlemesi ve düşman canında 40’tan 32’ye düşüş gösterdi. Kayıtta keşif, düşmana dokunarak saldırı ve yere bırakılan eşyaya dokunma yer alır. Eşya toplama sayaçlarla ayrıca doğrulandı (`ITEM_PICKUP_TEST.json`). Kayıt başı/sonu `GAMEPLAY_VIDEO_STATE.json` içinde.
- Gerçek iki parmak pinch denemesi zoomu değiştiremedi; test ortamının çoklu pointer enjeksiyon sınırı `ANDROID_MULTITOUCH.md` içinde açıklanmıştır. Konum ve tur sabit kaldı, ancak yakınlaştırma doğrulanmış değildir.

## Üretilen kanıtlar

- `SCENE_COMPARISON.png`
- `ZOOM_COMPARISON.png`
- `CHARACTER_POSE_COMPARISON.png`
- `gameplay_explore_combat_loot_65s.mp4`
- `PERFORMANCE.md`, `ANDROID_SCENES.md`, `CHARACTER_SCALE.md`, `ANDROID_MULTITOUCH.md`
