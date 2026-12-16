# İlerleme

## 2026-12-16 — İlk dikey oda ve Android açılış kilometre taşı
- Makine: macOS 27.3, arm64 Apple M2 Max GPU, 32 GiB RAM, 585 GiB boş disk. Metal 4 var; Xcode Metal Toolchain CLI bileşeni yok.
- Godot 4.7.2 stable; eşleşen Android export şablonları mevcut. OpenJDK 17.0.21 ve Android SDK/NDK/Build Tools mevcut. Godot 4.7 Android dışa aktarma gereksinimleriyle eşleşen platform 35, build-tools 35.0.1, NDK 28.1.13356709, CMake 3.10.2.4988404 yüklü.
- Özgün Gezgin, beş düşman ve Forgotten Dungeon konseptleri üretildi; ikon eklendi.
- İlk dikey oda: 5 farklı düşman görseli/takip/telegraph, hareket, üç aşamalı temel saldırı ve tampon, kaçınma, gölge/buz/alev becerisi, can/mana, menü/duraklat/ölüm akışı, dinamik uzun ekran düzeni.
- Godot headless import ve GDScript parse geçti. Smoke test geçti. 31 MB debug APK üretildi; API 37 Pixel_10_Pro_XL emülatöründe kuruldu/açıldı; oyun ekran görüntüsü ve 7,4 saniyelik gerçek oynanış videosu incelendi.
- Henüz tamamlanmayanlar: kare bazlı karakter animasyonları, boss, tam ekonomi/loot, kayıt, biyomlar, gerçek cihaz testi, performans ölçümü, ses ve release imzası.

## 2026-12-16 — Ekipman ve rastgele başlangıç temeli
- `pre-equipment-revision` Git etiketi, önceki temiz commit'i koruyor. Onaylı dungeon artwork değiştirilmedi.
- Seed'den deterministik ve filtresiz aktif/pasif seçim; 2 aktif, 5 pasif yuvası; başlangıç equipment boş. 100.000 seed kontrolünde 3.200/3.200 çift gözlendi.
- 40 aktif, 80 pasif ve 200 ekipman tanım kataloğu; equipment condition service; envanterde unique item instance temeli; atomik save ve yedek dosya yaklaşımı.
- Envanter prototipi HUD'a eklendi. 3 kılıç ve 9 arketip örnek ekipman ikonu üretildi ve temas sayfaları görsel olarak incelendi.
- Otomatik doğrulama: 100.000 rarity zarı (ölçülen dağılım `reports/LOOT_DISTRIBUTION.csv`), 100.000 seed ile 3.200 çift, eşya ve yetenek gereksinimi testleri.
- Eksik: her eşyanın özgün artwork/lore/localization'i, boss/sandık kaynaklarının dünya pickup akışına bağlanması, gerçek item skill effect/animation, tamamlanmış 80 passive runtime statları, inventory compare/merchant/sort, çok kat/boss akışı, Android yenileme APK testi. 200 tanım sayısı final içerik tamamlandı demek değildir.

## 2026-12-16 — Final revision görsel/harita doğrulama kilometre taşı (kısmi)
- Başlangıç ölçümü `previews/final_revision/before/` altına alındı. Kaynakta aktif scene tek statik Sprite2D ve tam ekran backdrop kullanıyordu; gerçek animation frame kaynakları ve floor graph yoktu. Bu nedenle eski animasyon revizyonları runtime görünümünü değiştirmiyordu.
- Üç kahraman adayı üretildi ve mobil ölçekte karşılaştırıldı. Aday 2 sahneye bağlandı; yürüyüş ve üç farklı silahsız combo sprite kareleri `AnimatedSprite2D/SpriteFrames` ile çalışıyor. Henüz 12 kare, tam 8 yön veya warrior/archer/assassin/mage animasyon kapsamı değildir.
- İlk kat 100×100 tile, 14 oda ve loop corridor ile üretiliyor; kamera takibi ve dokunarak A* yolu çalışıyor. 1000 seed testi oda sayısı, bağlantı, 2+ loop, tuzak spawn mesafesi ve yürüme rotalarını doğruladı. Tek dungeon biyomu ve basit oda şablonları var; 30 kat progression yok.
- Yeni modüler tile atlası, trap rune pulse, torch flicker, şeffaf hareketli fog ve 30 saniyelik sentezlenmiş dungeon ambiyansı eklendi. Onaylı `forgotten_dungeon_bg.png` değiştirilmedi. Bitkiler, fog-of-war/duvar görüşü, diğer biyom hareketleri ve çeşitli ortam SFX henüz yok.
- Inventory koyu obsidian/gold çerçeve, portre, 5 ekipman slotu, stat özeti ve 5 kolonlu grid ile güncellendi ve emülatör görüntüsünde incelendi. Eşya compare/satış/sıralama ve animasyonlu ekipmanlı hero preview eksik.
- `./test.sh`: smoke test ve 1000 seed dungeon testi geçti; smoke test sürecinde ambience WAV/playback için ObjectDB/resource exit uyarısı sürüyor. 128×128 dünya denemesi Android'de başlangıç ekranında uzun kaldığı için geri alındı; son tasarım 100×100 haritada 17–20 tile odalar kullanıyor.
- 100×100/17–20 build Android debug APK olarak dışa aktarıldı, emülatöre kuruldu ve yeni run açıldı. Gerçek emülatör 10,65 saniyelik video kaydı alındı; logcat'te fatal/ANR/script error filtresi boştu. APK imzası v2/v3 doğrulandı.
- Bu checkpoint tam sürüm değildir. 30 kat, 6 boss/biome, oynanabilir 120 yetenek, 200 özgün eşya sanatı, ending ve cihaz kalite/test kapsamı eksiktir.
