# Stage 04.6 — Full QA özeti

## Sayılar

- Ana oyun senaryo matrisleri: 976/976 PASS. Masaüstü 480 saldırı kombinasyonu, Android emülatörü 480 gerçek dokunmalı saldırı ve Android idle 16 yön/donanım durumu.
- FAIL: 0.
- BLOCKED: 280 tekrarlı hareket/kaçış senaryosu. İstenen 14 etkileşim × 20 Android tekrarı bu koşuda tam otomatikleştirilmedi; bazı davranışlar masaüstü regresyonunda tekil olarak kapsandı. Bunlar PASS sayılmadı.
- Godot regresyonları: 11 suite PASS; pytest: 2 PASS.
- Android dayanıklılık: QA build'de 600 saniye otomatik koşu ve 20 sahne aç/kapat döngüsü tamamlandı. Son production APK ayrıca 35 saniye komutsuz bekleme boyunca açık kaldı.

## Değişiklikler

- Boş zemine dokunma artık sonradan saldırıya dönüşmeyen `move` niyetidir. Dolu hedef karo için güvenli erişilebilir alternatif aranır.
- Bilinçli hedefe yaklaşma, çevrede düşman görünmesi nedeniyle iptal edilmez. Keşif yürüyüşü tehdit görünce durur.
- Sahne çıkışında ses çalarları durdurulup WAV referansları bırakılır.
- Idle klibi sakinleştirildi: 8 yön × 12 kare, 2,4 FPS, 5 saniye döngü. Ayak/zemin satırları ve alfa silueti sabit; saldırı/hit/death kilidi idle tarafından ezilmez.

## Son paket doğrulaması

- `builds/android/LAG_04_6_Verified.apk` Android Debug export'u üretildi, v2/v3 APK imzası doğrulandı ve `com.umutyasar.lag` olarak ARM64 GPU host Android emülatörüne kuruldu.
- APK SHA-256: `19c3b42dda3ef34a1a6169844e1b32fd1a43c19fb3d085d219b13880947abcd4`.
- Production açılış ekranı ve devam edilen oyun ekranı görüntülendi. QA düğmeleri production APK'da yok.
- Gerçek Android cihaz bağlı değildi; fiziksel cihaz doğrulaması yapılmadı.

## Açık noktalar

- İstenen 280 Android tekrarlı hareket/kaçış denemesi bu aşamada engellenmiş durumda.
- Bazı headless Godot testleri kapanırken ObjectDB/resource sızıntı uyarısı veriyor. Android oyun oturumunda fatal hata gözlenmedi; uyarı kökü tamamen giderilmiş sayılmıyor.
- Emülatör uzun koşusunda ortalama FPS 59,18; p1 düşük FPS 28 ve en düşük örnek 1 FPS. 60 FPS her örnekte garanti edilmedi.
