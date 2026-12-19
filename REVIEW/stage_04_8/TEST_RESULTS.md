# Stage 04.8 — Kamera, harita ve ölçek testi

## Değişiklikler

- Dikey kamera alanı 9–11 mantıksal karo arasında sınırlandı; başlangıç ve varsayılan 10 karo. Kamera zoom tercihi profil ayarlarında `camera_columns` olarak saklanıyor.
- Kamera oyuncu kökünü doğrudan izliyor; smoothing kapalı, dönüş animasyonları kameraya aktarılmıyor. HUD `CanvasLayer` üzerinde kaldığından kamera zoom'undan etkilenmiyor.
- İki parmak hareketi 9–11 karo alanına göre zoom'u değiştiriyor. Dokunma noktaları release anında çözülüyor; kamera dönüşümü terslenerek world konumu bulunuyor.
- Hero V3 sprite ölçeği 0.48; animasyon profili ayak ankrajı oyuncu kökünde tutuluyor. Harita ve karakter nearest texture filtresi kullanıyor.
- Düşmanların çizim yüksekliği 0.6–2.5 karo aralığındaki görsel sınıflarla ayrıldı; `target_radius` sabit kaldı.
- Yeni katlarda 5–7, 7–11 ve 12–16 karo aralıklarında 14 oda, 1–3 karo koridorlar üretiliyor. Eski kayıtlardaki 17–20 karo oda sınırları algılanıp eski harita düzeniyle tekrar kuruluyor; test cihazındaki mevcut kayda dokunulmadı.
- Küçük odalarla yapılan düşman yerleştirme sırasında uygun oda alternatifi tükenmeden bırakılmaması sağlandı; kat başına düşman bütçesi ve savaş sistemi değişmedi.

## Test sonuçları

- `./test.sh`: animasyon, idle, savaş, dokunma navigasyonu, grid, 1.000 seed, nüfus kalıcılığı, tur sistemi ve kamera/ölçek kontrollerinin tamamı geçti.
- Grid testi: 8 yön, çapraz rota adımları ve 900/900 karo merkezi örneği geçti. Ham koordinat örnekleri [TILE_CENTER_TESTS.csv](TILE_CENTER_TESTS.csv) dosyasında.
- Harita üretimi: 1.000 seed üzerinde 14 oda, oda sınırları, koridor genişliği, erişilebilirlik ve güvenli tuzak testleri geçti.
- Hero/kamera testi: 10 karo varsayılanı, 9–11 sınırları, ekran/world dönüşümü, HUD bağımsızlığı, nearest filtre ve düşman görsel sınıfları geçti.
- Android emülatöründe ARM64 APK kuruldu ve çalıştırıldı. Eski kayıt Continue ile açıldı. QA dokunuşlarından sonra kayıt yedeği birebir geri kondu; SHA-256: `f8dffbc7c5e0da42b01a70bb7c36c1dd077355ce3f3fe39d142b097e25387a51`.
- Gerçek Android ekran yakalamaları: 9:16, 9:19.5, 9:20; 9, 10, 11 karo zoom örnekleri ve [android_gameplay.mp4](android_gameplay.mp4) (30 saniye; gerçek cihaz kaydı).
- APK imzası Godot debug anahtarıyla doğrulandı (v2/v3). Dosya: `game/builds/android/LAG_04_8_CameraScale.apk`.

## Ölçüm kapsamı ve kalan doğrulama

`performance_samples.csv` Android `dumpsys gfxinfo`/PSS örneklerini içerir. Normal kalite/60 FPS profiliyle uygulama emülatörde 10 dakika açık kaldı. Android gfxinfo native Godot SurfaceView karelerini raporlamadığı için 0 kare gösterdi ve bu sayaç Engine FPS/GPU frame-time ölçümü olarak kullanılamaz. Alınabilen PSS örnekleri 172,731–172,907 KB aralığındaydı. CSV örneklemesi oturum çakışması nedeniyle seyrek; kare hızı hedefi için güvenilir bir cihaz içi profiler kaydı alınmadı. Fiziksel multi-touch cihaz otomasyonu da tamamlanmadı; pinch sınırları headless Godot testiyle ve Android görüntüleri profildeki 9/10/11 ayarlarıyla kontrol edildi. Oda boyutları 1.000 seed otomasyonuyla doğrulandı; her oda sınıfı için ayrı Android ekran görüntüsü alınmadı.
