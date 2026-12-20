# 04.8.2 — Performans ve regresyon

## Android koşusu

- Cihaz: Android Emulator `sdk_gphone64_arm64`, API 37, dikey 720×1600 (9:20); emulator host renderer: Apple M2 Max / Metal üzerinden OpenGL ES 3.0 Compatibility.
- Godot: 4.7.2. Emülatör ölçüm CSV'sindeki son 1.000 kare, 71.229–87.879 saniye aralığını kapsıyor.
- `Engine.get_frames_per_second()`: ortalama 60, P1 60, minimum 60 FPS.
- Kare süresi: ortalama 16.663 ms, P95 18.996 ms, P99 20.054 ms, maksimum 21.105 ms.
- `_process` ölçümü: ortalama 9.875 ms, P95/P99 16.865 ms. Bu Godot süreç ölçümüdür; Android sistem CPU yüzdesi değildir.
- Aynı QA oyun sahnesinin son 10 saniyesindeki 70 metrik örneği: ortalama 59.93 FPS (min 59), ortalama 63.6 draw call (41–97), 285 render object (200–473), ortalama 117.7 MiB texture belleği (108.1–141.5 MiB), ortalama süreç zamanı 9.87 ms. Örnekleme aralığında test köprüsü RPC beklemeleri de vardır.
- Ekran kayıtları `adb shell screenrecord` ile doğrudan Android yüzeyinden alındı. 8 yön videosu 14.99 s, hareket başlangıç/duruş videosu 19.86 s; yavaşlatılmış kayıt aynı canlı kaydın 2× zaman uzatılmış kopyasıdır.
- Gözlenen host renderer Godot logundan doğrulandı. GPU süresi donanım profiler'ıyla ölçülmedi; 10 dakikalık soak koşusu yapılmadı.

## Regresyonlar

- `godot --headless --path game --script res://tests/hero_visual_test.gd`: geçti. 8 yönlü locomotion atlasları, eylem/tepki klipleri ve 100 yerel klip geçişinde root scale `0.48` kaldı.
- Kaynak atlas denetimi: idle/walk/run için 8 yön × 12 kare = 288 kaynak kare, alfa >100; önce/sonra toplam 576 kayıt `ANATOMICAL_MEASUREMENTS.csv` içinde.
- İzole Android QA komutu: 100 walk/run/idle döngüsü, 8 yön; `root_locked=true`, `turn_unchanged=true`, her örnekte X/Y ölçeği 0.48.
- Android gerçek oyun dokunuş otomasyonu: N, NE, E, SE, S, SW, W, NW yönlerinde birer komşu kare; her adım tam bir tur tüketti. Detaylar `ANDROID_EIGHT_DIRECTION_MOVEMENT.csv`.
- Üretim APK'sı imzalandı, doğrulandı, mevcut paket üstüne `adb install -r` ile kuruldu ve menü açıldı. Ekran görüntüsü `main_menu_android.png`.
- Menü oynarken AudioFlinger'da üretim paketine ait bir aktif audio track görüldü. Android shell ekran kaydı sistem sesini içermediğinden işitsel kayıt veya dinleme iddiası yoktur.
- Mevcut aktif koşu dosyası kurulum öncesindeki JSON yedeğinden geri yüklendi; yeni oyun başlatılmadı. Kamera, tur, harita üretimi ve oyun kayıt şeması değiştirilmedi.

## APK

`game/builds/android/LAG_04_8_2_AnimationMusic.apk` — arm64-v8a; APK Signature Scheme v2 ve v3 doğrulandı. Bu çıktı Godot Android Debug preset'iyle debug anahtarı kullanılarak imzalanmıştır.
