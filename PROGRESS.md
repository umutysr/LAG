# İlerleme

## 2026-12-16 — İlk dikey oda ve Android açılış kilometre taşı
- Makine: macOS 27.3, arm64 Apple M2 Max GPU, 32 GiB RAM, 585 GiB boş disk. Metal 4 var; Xcode Metal Toolchain CLI bileşeni yok.
- Godot 4.7.2 stable; eşleşen Android export şablonları mevcut. OpenJDK 17.0.21 ve Android SDK/NDK/Build Tools mevcut. Godot 4.7 Android dışa aktarma gereksinimleriyle eşleşen platform 35, build-tools 35.0.1, NDK 28.1.13356709, CMake 3.10.2.4988404 yüklü.
- Özgün Gezgin, beş düşman ve Forgotten Dungeon konseptleri üretildi; ikon eklendi.
- İlk dikey oda: 5 farklı düşman görseli/takip/telegraph, hareket, üç aşamalı temel saldırı ve tampon, kaçınma, gölge/buz/alev becerisi, can/mana, menü/duraklat/ölüm akışı, dinamik uzun ekran düzeni.
- Godot headless import ve GDScript parse geçti. Smoke test geçti. 31 MB debug APK üretildi; API 37 Pixel_10_Pro_XL emülatöründe kuruldu/açıldı; oyun ekran görüntüsü ve 7,4 saniyelik gerçek oynanış videosu incelendi.
- Henüz tamamlanmayanlar: kare bazlı karakter animasyonları, boss, tam ekonomi/loot, kayıt, biyomlar, gerçek cihaz testi, performans ölçümü, ses ve release imzası.
