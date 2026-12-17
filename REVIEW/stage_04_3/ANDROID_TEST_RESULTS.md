# Android emülatör test sonuçları

## Ortam

- Android Emulator: `sdk_gphone64_arm64`, API 36 / Android 17
- Ekran: 1344×2992, 480 dpi
- Render yolu: OpenGL ES 3.1, ANGLE/SwiftShader (yazılım)
- Paket: geçici Stage 04.3 QA ana sahnesi kullanan debug APK; QA sahnesi production ana sahnesi değildir.
- Giriş: `adb shell input tap` ile gerçek Android dokunma olayları.

## Gerçek cihaz üstünde gözlenenler

| Senaryo | Sonuç | Kanıt |
|---|---|---|
| QA sahnesinin açılması, Hero v3 ve gerçek düşmanın yüklenmesi | Geçti | `android_relaunch.png` |
| Silahsız düşmana dokunma ve yakın saldırı | Kısmen geçti: saldırı yayı/animasyonu görüldü; QA hedef canı 1000→992 oldu | `android_melee.mp4`, `android_melee.png` |
| Kılıç saldırısı | Geçti: yakın saldırı ve 27 hasar göstergesi ekranda görüldü | `android_sword.png` |
| Ağır silah saldırısı | Geçti: ayrı ağır saldırı pozu/etki ve 31 hasar göstergesi görüldü | `android_heavy.png` |
| Hançer saldırısı | Dokunmatik test uygulandı; görsel kayıtta saldırı/temas var, tek başına ayrıntılı hasar doğrulaması sınırlı | `android_dagger.png` |
| Yay saldırısı, 4 karo (128 dünya pikseli) mesafede | Geçti: karakter yayı kaldırdı, ok ekranda uçtu; daha sonraki karede düşman canı 1000→990 oldu. Oyuncu hedefe yaklaşmadı | `android_ranged.mp4`, `android_bow_impact.png`, `android_bow_after.png` |
| Düşmandan hasar alma | Geçti: tehlike halkası ve oyuncu can çubuğunda düşüş gözlendi | `android_melee.mp4` |
| 60 saniye eylemsiz bekleme | Otomatik test geçti; Android'de aynı süreli ayrı bekleme kaydı alınmadı | `TEST_RESULTS.md` |
| Asa saldırısı, yönlerin tümü, duvar arkası engeli, hızlı dokunma çift aksiyon testi | Otomatik/masaüstü regresyon kapsamı var; Android üzerinde bu turda tam doğrulanmadı | `TEST_RESULTS.md` |
| Ölüm animasyonu Android doğrulaması | Tamamlanmadı; Android videosunda ölüm animasyonu kanıtı yok | — |
| Godot/Android script hataları | Yakalanan ADB logcat aralığında `SCRIPT ERROR`, `AndroidRuntime` hatası yok | ADB logcat |

## Kayıt sınırlaması

Emülatör `screenrecord` 1344×2992 boyutunda H.264 başlatamadı; sistem 720×1280'e geriledi. Kayıtların gerçek ölçülen hızı yaklaşık 0,67 FPS olduğundan bunlar akıcı performans kanıtı değildir. Dokunmalar ve saldırı sonucu ayrı Android ekran görüntüleriyle de doğrulandı.

### Son QA yenilemesi

Ölüm testini hızlandırmak için yalnızca debug QA sahnesine `Canı 18'e indir` kontrolü eklendi. Bu yenilemenin imzalı APK'sı emülatöre kuruldu; Godot ana döngüsü başladı ancak 3 dakikadan uzun süre beyaz yüzey ve yüksek CPU kullanımıyla kaldı. Son logcat aralığında GDScript/AndroidRuntime hatası yoktu. Beyaz ekranı başarılı test olarak saymıyorum; ölüm butonu, asa ve ölüm klibi bu son APK ile doğrulanamadı. Önceki çalışır QA paketinde yumruk, kılıç, ağır silah ve yay gözlemleri yapıldı. `android_white_screen_failure.png` bu başarısız açılışın gerçek emülatör görüntüsüdür.

### Production APK açılış doğrulaması

`LAG_04_3_CharacterCombat.apk` imza doğrulamasından sonra aynı Android 17 emülatörüne kuruldu. Uygulama ana menüyü açtı; Devam düğmesine gerçek ADB dokunuşuyla basınca kat 01 oyun sahnesi yüklendi. Ekranda Hero v3, dungeon ve düşman görünür durumdaydı (`android_release_menu.png`, `android_release_gameplay.png`). Bu doğrulama production APK'nın başlatılabildiğini ve ilk oyun sahnesini yüklediğini gösterir; tüm savaş senaryolarının Android doğrulaması değildir.
