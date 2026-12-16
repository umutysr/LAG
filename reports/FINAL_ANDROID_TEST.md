# Final Android doğrulaması — 2026-12-16

- Hedef: Android Studio sanal cihazı `Pixel_10_Pro_XL`, emulator serial `emulator-5554` (API 37).
- Paket: `com.umutyasar.lag`; debug APK, Godot 4.7.2 Android export.
- `./build_android.sh`: APK dışa aktarma, debug imzalama ve Godot export doğrulaması başarılı.
- 128×128 harita denemesi açılış çizimini uzattığı için geri alındı. Son 100×100 harita/17–20 tile oda APK'sı tekrar dışa aktarıldı, emülatöre kuruldu ve yeni run açıldı. Güncel first-floor ekran görüntüsü ve 10,65 saniyelik gerçek emülatör gameplay kaydı `previews/final_revision/after/` altında.
- Son kaydın görünen bölümünde player, 5 düşman ve telegraph/atak UI'sı var. `adb logcat` filtresinde bu kontrolde FATAL/ANR/SCRIPT ERROR görülmedi. Fiziksel cihaz ve emulator ses çıkışı doğrulanmadı (AVD sessiz yapılandırma).
- APK boyutu 36.414.325 byte; SHA-256 `8096f97f562bfda7e07bb7c56acfd5f5508cca0733980b3a8e17e98a09f889b7`; `apksigner verify` v2/v3 başarılı.
- Fiziksel Android cihazda test yapılmadı.
- FPS, bellek, gerçek cihaz ses çıkışı, lifecycle save/resume ve uzun oynanış ölçülmedi.
- Bu build tam içerik/release build değildir. Üretim imza materyali kullanılmadı.
