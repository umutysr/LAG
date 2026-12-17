# Aşama 04.4 doğrulama özeti

## Geçenler

- `./test.sh`: animasyon varlık indeksi; smoke; dokunarak navigasyon; animasyon kapsamı; hero görsel testi; 1000 seed zindan üretimi; kalıcı düşman nüfusu; menzil/duvar/mermi savaşı; tur sistemi doğrulamaları geçti.
- Android API 37 ARM64 host-GPU AVD'de gerçek `main.tscn` QA build'i görüntülendi; gerçek Android dokunma girdileriyle QA ekran kaydı alındı.
- Android sahne oluştur/kapat testi 20 döngü tamamlandı; monoton bellek artışı saptanmadı.
- APK export Godot tarafından tamamlandı; APK imzası `apksigner verify --verbose` ile v2/v3 doğrulandı.
- AVD yapılandırmasında `hw.gpu.mode=host` kalıcı ayarlandı; M2 Max renderer SurfaceFlinger ve emulator host logunda doğrulandı.
- Production APK gerçek AVD'ye kuruldu ve ana menü görüntülendi (`production_apk_runtime.png`). Boş yedek kaydın JSON parse gürültüsü için koruma eklendikten sonra yeniden build alındı.

## Sınırlamalar / uyarılar

- `tap_navigation_test.gd` ve `turn_system_test.gd` kapanışında 2 ObjectDB instance ile 1 resource uyarısı sürüyor. Bu aşamada uyarı kök nedeni kesin giderilmedi; 20 Android lifecycle döngüsünde büyüyen nesne sayısı veya OOM görülmedi.
- 30 saniyelik Android AVD kaydı 29.55 sn ve yaklaşık 18.3 FPS ortalamalıdır; akıcı video ve yoğun sahnelerde FPS hedefi karşılanmadı.
- Test koşullarının tamamı fiziksel Android cihazda uygulanmadı. Idle 60 sn, lifecycle arka plan/devam, save/load, bütün yönlerde saldırı, ölüm, mermi duvar çarpması ve tehlikede otomatik yürümenin durması için ayrı uçtan uca Android QA eksik kaldı.
- AVD render sorunu düzeltilmiş olmakla birlikte ilk soğuk açılışta shader/texture hazırlığı gecikmesi vardır. Donanım renderer emülatörü fiziksel cihaz doğrulaması sayılmaz.

## Artefaktlar

- Runtime ekran görüntüleri ve video bu klasördedir.
- Gerçek AVD lifecycle ölçümleri: `memory_cycles_android.csv`.
- Production main scene APK: `../../game/builds/android/LAG_04_4_Stable.apk` (debug keystore imzalı, doğrudan test kurulumu için).
