# Aşama 04 test sonuçları

## Geçti
- `./test.sh`: asset validator; Godot proje importu; smoke; tap navigation; ability animation coverage; hero visual; dungeon generation; persistent population; combat system.
- Hero visual: 8 yön idle/walk/run, 10 authored reaction/weapon clip × 12 ayrı frame, 6 saldırı stili ayrımı, animation event/feet pivot kontrolleri geçti.
- Regressions: joystick yok; dokunma/rota değiştirme/koridor/idle, pause/continue ve UI tüketimi geçti. Dungeon 1000 seed; kalıcı nüfus ve 24 savaş kontrolü geçti.
- Android API 37 emulator, `emulator-5554`: production APK `adb install -r` başarılı, oyun açıldı, screenshot alındı; son log taramasında FATAL/ANR/SCRIPT ERROR/PARSE ERROR bulunmadı. Gerçek touch movement videosu 14.77 saniye.
- APK imza doğrulaması: apksigner v2 ve v3 geçti; SHA-256 oyun build raporuna eklenecek.

## Geçmedi / doğrulanamadı
- Ayrı Android test sahnesi silah seçim düğmelerinden sonra beyaz ekran verdi. Emülatörde yay/asa/unarmed combat gerçek dokunma testi bu nedenle tamamlanamadı. Üretim build'de Android savaş testi doğrulanmış sayılmaz.
- Fiziksel Android cihaz testi yapılmadı. Emulator kaydı codec sınırı nedeniyle 30 saniyeye uzatılamadı; sağlanan gerçek kayıt 14.77 saniyedir.
- Otomatik testlerin bazılarında Godot kapanışında ObjectDB/RID/audio resource leak uyarıları sürüyor; testler PASS sonucu ile tamamlandı.
