# Stage 05 — Android doğrulama notları

Tarih: 2026-12-20 · cihaz: `emulator-5556`, Android ARM64 emulator · renderer logu: OpenGL ES 3.0, “Google (Apple) Android Emulator OpenGL ES Translator (Apple M2 Max)”. QA uygulaması ayrı `com.umutyasar.lag.stage05qa` paketinde çalıştı; ürün paketinin mevcut verisi kaldırılmadı.

## Tamamlananlar

- `LAG_05_QA.apk` kuruldu; izole QA sahnesi üzerinden üretim oyun sahnesi başlatıldı.
- 9:20 (720×1600) cihaz framebuffer’ında Floor 01–05 canlı sahne ekran görüntüleri alındı: `android_floor_01.png` … `android_floor_05.png`. `five_floors_android.png` bu gerçek ekran görüntülerinin karşılaştırma tablosu; `reference_vs_actual_floor01.png` kullanıcı Floor 01 referansını gerçek oyunla yan yana gösterir.
- Her kat için Android `screenrecord` H.264 kaydı alındı: `floor01_live_android.mp4` (20 s), `floor02_live_android.mp4`–`floor05_live_android.mp4` (her biri 12 s). Kaydedilen videolar ADB screencap değil, Android ekran kaydıdır; kısa touch komutları oyun sahnesine gönderildi.
- `boss_arena_android.png`, `boss_telegraph_android.png`, `boss_after_dodge_android.png` ve `boss_fight_live_android.mp4` gerçek QA oyun ekranından alındı. Boss QA fixture’ı yalnızca izole QA save’inde canı düşürülmüş ve sıradan düşmanları gizlenmiş karşılaşmadır. Hammer telegraph üç karo üzerinde çıktı; işaretli karodan kaçınca ilk telegraph çözümünde HP 100 kaldı. Sonraki zincir/kaçış denemesinde HP 78’e indi. Bu gerçek boss tamamlaması değildir; boss ödül/ölüm/çıkış akışını doğrulamaz.
- Ürün `LAG_05_ForgottenVaults.apk` mevcut `com.umutyasar.lag` paketinin üzerine `adb install -r` ile kuruldu; uygulama açılış menüsü görüntülendi. `install -r` kullanıcı verisini korudu; ürün paketinde oyun başlatma/Continue seçimi yapılmadı.
- Android logunda yeni çalıştırmada parse/runtime `SCRIPT ERROR` görülmedi; bir eski QA oturumunun bilinen parse hatası yeni build’den öncedir ve düzeltilmiş QA APK yeniden kuruldu.

Üretim APK: `LAG_05_ForgottenVaults.apk` · 68 MiB · APK v2/v3 imzası doğrulandı. SHA-256: `7c404304380140b1d2ff078dc6fbd7199fcdcdad8d52de7a61073dc7fdf77056`.

## Çalıştırılmayan kabul testleri

- 9:16 ve 9:19.5 cihaz profilleri, 9/10/11 kamera ve güvenli alan kontrolleri.
- Tüm beş katın 200 Android/seed içerik doğrulaması; anahtar-kapı ve tematik tuzak akışları. Otomasyon yalnız Godot headless 200 seed × 5 tema kontratını çalıştırır.
- Envanterden gerçek silah kuşanma ile tek-weapon düğmesi, 2 aktif becerinin koşul/cooldown/mana davranışı, iksir tüketimi, saldırı menzili/iptali ve eşit uzak hedef sırası için Android matrisi.
- Bossu gerçek başlangıçtan yenilgiye kadar oynama, kalıcı kayıt/Continue kontrolü.
- Normal/ağır efekt 10 dakika FPS/frame-time/memory profili.

Tam sahne/Android kabulü verilmedi; mevcut APK bir ara milestone build’idir.
