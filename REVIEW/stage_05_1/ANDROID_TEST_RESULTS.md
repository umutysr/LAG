# Android ve regresyon testleri

## Ortam

- Godot 4.7.2
- Android emulator: `emulator-5556`, ARM64, 720×1600 (9:20)
- İzole QA paketi: `com.umutyasar.lag.stage05qa`
- Üretim paketi: `com.umutyasar.lag`

## Sonuçlar

`./test.sh` tamamlandı. Başarılı kontroller:

- 8 yönlü hareket/saldırı temel regresyonu ve dokunma navigasyonu
- 900/900 tam karo merkezi testi; 8 yön ve diyagonal 5/5 tur
- Animasyon kapsamı ve 100 hareket başlatma/durdurma geçişi
- 1000 seed oda bağlantısı ve Stage 05 için 1000 kat/tema üretim sözleşmesi
- Kalıcı düşman nüfusu, kayıt/yükleme, savaş menzili ve görüş hattı
- Tur sistemi, idle ve 9–11 karo kamera ölçeği

Yeni başlangıç koordinatı değişikliğinden sonra `smoke_test.gd` tekrar geçti. APK imzası `apksigner` ile doğrulandı; üretim APK'sı Android emülatörüne kuruldu ve başlatıldı. QA görselleri yalnızca izole QA paketinde üretildi; üretim kaydı silinmedi.

## Görsel ve performans notu

Android ekranından 60 saniyelik kayıt `live_gameplay_60s.mp4` içinde mevcut. Emülatör QA HUD örneğinde yaklaşık 655 draw call, 163 MiB texture belleği ve 66.9 ms process/frame ölçümü görüldü. Bu örnek kararlı 60 FPS hedefini doğrulamıyor; ölçüm performans başarısı olarak raporlanmamalıdır.
