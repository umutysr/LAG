# Stage 04.3 regresyon testleri

`./test.sh` Godot 4.7.2 ile çalıştırıldı. Başarılı test işaretleri:

- `ANIMATION_ASSETS_PASS`: 120 sabit yetenek kimliği, 600 seviye profili ve 120 ses cue doğrulandı.
- `SMOKE_TEST_PASS`: run başlangıcı, tek darbeli saldırı, tekrar saldırmama, Hero v3 yetenek gövdesi ve aksiyon kilidi.
- `TAP_NAVIGATION_PASS`: joystick yok, rota/tek karo aksiyonları, envanter ve pause regresyonu.
- `ANIMATION_RUNTIME_COVERAGE_PASS`: 40×5 aktif seviye animasyon olayı ve 80×5 pasif motif; 600 kontrol.
- `HERO_VISUAL_PASS`: 8 yön idle/walk/run ve 11 aksiyon/tepki klibi × 8 yön × 12 kare; poz farkı ve olay kareleri.
- `DUNGEON_GENERATION_PASS`: 1000 deterministik seed.
- `PERSISTENT_POPULATION_PASS`: kalıcı öldürmeler, kayıt/yükleme, kat seedleri ve 1000 seed kontrolü.
- `COMBAT_SYSTEM_PASS`: silah menzili, yaklaşma, görüş hattı ve mermi temas zamanı.
- `TURN_SYSTEM_PASS`: eylemsiz zamanda durma, tek aksiyon, telegraph, cooldown ve sıra kaydı.

İlk tam koşuda `persistent_population_test.gd` sekme/boşluk girintisi hatası verdi; düzeltildi ve sonraki koşuda geçti. Animasyon kapsam testindeki ses playback'leri test kapanışında asenkron serbest kaldığı için 0,5 saniye audio cleanup eklendi; verbose hedefli koşu artık ObjectDB/resource leak uyarısı üretmedi.

Son tam `./test.sh` koşusu 17.12.2026 tarihinde çıkış kodu 0 ile tamamlandı; dokuz PASS işaretinin tamamı alındı. Koşu günlüğü geliştirme makinesinde `/tmp/lag-stage43-tests-final.log` konumundaydı. Android test sınırlamaları `ANDROID_TEST_RESULTS.md` içindedir.

### Kapanış uyarıları

Kapanışta `smoke_test.gd` ve `turn_system_test.gd` için 2 ObjectDB nesnesi / 1 audio kaynağı sızıntı uyarısı kaldı. Ayrıntılı smoke incelemesi kaynak olarak `W03.wav` playback'ini gösterdi; animation coverage testindeki audio cleanup düzeltildi ve onun verbose çalışması temiz. Smoke/turn uyarıları hâlâ çözülmedi; gameplay test sonuçlarını başarısız yapmıyor ancak tamamen temiz kapanış olarak raporlamıyorum. Android QA son yenilemesinde beyaz ekran gözlendi; Android ölüm ve asa senaryoları doğrulanamadı.

Production APK: `game/builds/android/LAG_04_3_CharacterCombat.apk`; apksigner v2/v3 doğrulaması başarılı. SHA-256: `e2ef8d118d5faa3aa7a594236db83382eaedac6afac3e4f540e9390100c11a2a`.
