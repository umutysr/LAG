# Aşama 04.2 — Test sonuçları

## Otomatik testler

- Turn manager testi: **PASS** — 60 saniye komutsuz bekleme, düşman telegraph/sonraki aksiyonda saldırı, tek komut/tek saldırı, gerçek zaman cooldown sabitliği, zehirin oyuncu aksiyonunda ilerlemesi, geçersiz ve kilitli yeteneklerin ücretsiz olması, scheduler kaydet/yükle.
- Hız oranları: **PASS** — hız 100:100 1:1; oyuncu 150/düşman 100 oranı 3 oyuncu aksiyonunda 2 düşman aksiyonu; düşman 150 oranı 2 oyuncu aksiyonunda 3 düşman aksiyonu; düşman 50 oranı 2 oyuncu aksiyonunda 1 düşman aksiyonu.
- Tap navigation: otomatik test 10 kare rotayı 10 ayrı aksiyon olarak doğruladı.
- Mevcut aşama regresyonları: `./test.sh` **PASS** — animasyon varlık kontrolü, smoke, dokunarak hareket, animasyon kapsaması, hero görsel testi, 1000 seed zindan üretimi, kalıcı nüfus/kayıt, menzil/görüş/mermi ve tur sistemi testleri geçti.
- Test teardown'ında Godot 2 ObjectDB nesnesi ve 1 resource kullanımda uyarısı bıraktı; test komutunun çıkış kodu 0 ve işlevsel assertions başarılı.
- Godot: 4.7.2.stable; proje editör taraması ve Android dışa aktarma kullanıldı.

## Android emülatörü

- Aygıt: Android Emulator `sdk_gphone64_arm64`, 1344×2992, 480 dpi.
- APK uygulaması açıldı; ana menüden oyun sahnesine geçildi.
- Son APK üzerinde gerçek ekran dokunuşlarıyla zemine hedef verildi ve karakterin hareketi gözlendi. `automatic_walking.mp4` 24.89 saniyelik gerçek ekran kaydıdır.
- Son APK oyun sahnesi 60.42 saniye dokunulmadan kaydedildi (`waiting_test.mp4`). Görsel dünya animasyonları sürerken düşman veya oyuncu aksiyonu başlatan bir giriş yapılmadı. Mantıksal eylemsizlik ayrıca Godot testinde 60 saniye doğrulandı.
- Android ekran kaydı codec'i 1344×2992 için açılamadığı için emulator screenrecord 720×1280'e düştü.
- Android emülatöründe fiziksel dokunma ile düşmana saldırı senaryosu doğrulanmadı; kayıt sırasında ekranda görünür düşman yoktu. `turn_based_combat.mp4`, mevcut ana oyun sahnesini, test düşmanını ve tek saldırı/yanıt sırasını kullanan gerçek Godot runtime önizlemesidir; Android cihaz kaydı değildir.
- Fiziksel cihaz testi yapılmadı.
