# Stage 04.6.2 — doğrulama kaydı

## Emülatör

- AVD: Pixel_10_Pro, Android 37 / API 37, `emulator-5554`
- Görüntü: 1280×2856 px; AVD yazılım GLES renderer (SwiftShader)
- APK: `builds/android/LAG_Debug.apk` (debug, arm64-v8a)
- Kurulum/açılış: son APK temiz uygulama verisiyle yeniden kuruldu; menüden yeni run açıldı ve oyun/hero sahnesi görüntülendi. Son build üzerinde çapraz dokunuş yapıldı.
- Son APK SHA-256: `cc7b6d1c2a69b1c90a185f1391eb8568827aeb021570aee534bc947574129d4a`.

## Gerçek dokunma/video

- `eight_direction_movement.mp4`: sekiz komşu yön hedeflerine dokunma sırası ve oyun ekranı kaydı.
- `diagonal_movement.mp4`: çapraz hedefe gerçek ADB dokunuşu ve oyun kaydı.
- `tile_center_test.mp4`: aynı karo üzerindeki 3×3 iç nokta dokunuşları, 9 ADB dokunuşu.
- `android_diagonal.png`: emülatör oyun ekranı.
- `idle_walk_run_comparison.png` atlas kaynak karelerinden hazırlanmış aynı yön/tuval/zoom karşılaştırmasıdır. `character_scale_comparison.mp4` bu kaynak karşılaştırmasının 5 saniyelik inceleme videosudur; Android runtime animasyon videosu değildir.

Gerçek AVD’de 8 yön için 8 dokunma yönü gösterildi, ancak bu video her yön için ayrı 3 karo adımını veya 8 yön saldırı/kaçış davranışını ölçmüyor. 900 gerçek ADB dokunuşu da çalıştırılmadı. 900 satırlı CSV, motor koordinat fonksiyonunda 100 yürünebilir karo × 9 iç örnek testidir.

## Godot otomatik regresyonu

`./test.sh` şu kapsamlarda çalıştırıldı: varlık kataloğu ve calm-idle doğrulaması; smoke; tap navigation; 04.6.2 grid; animasyon runtime coverage; hero visual; 1000 seed dungeon; persistent population/save-load; combat/LOS; turn scheduling; idle/no-time. Çıktı tamamlandığında sonucu buraya ekle.
