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
