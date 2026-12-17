# Görev 04 Android doğrulaması

- Cihaz ortamı: Android Studio emulator `sdk_gphone64_arm64` (emulator-5554); fiziksel cihaz değil.
- Üretim APK'sı: `builds/android/LAG_04_HeroRework.apk` (42 MB).
- İmza: apksigner v2 ve v3 doğrulandı.
- SHA-256: `ea33af9d1e45487cf76f6e88bd84ad124ea7a7f2a1704e73ac56fceedfdce29b`
- Kurulum: `adb install -r` başarılı. Uygulama başlangıç sahnesi, yeni run ve 1. kat ekranı açıldı; ekran görüntüsü `REVIEW/stage_04/final_android_launch.png`.
- Son logcat taramasında FATAL EXCEPTION, ANR, Godot SCRIPT ERROR veya Parse Error eşleşmesi yok.
- Gerçek emulator tap-to-move kaydı 14.769 saniye; `REVIEW/stage_04/android_gameplay.mp4`.
- Android'de savaş/weapon style dokunma testleri tamamlanmadı. QA sahnesi beyaz ekran verdiği için bu kontrol bloklandı. Fiziksel cihaz testi yok.
