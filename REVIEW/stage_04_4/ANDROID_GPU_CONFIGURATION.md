# Android emülatör yapılandırması

- Geliştirme ana makinesi: Apple Silicon **M2 Max**, macOS.
- AVD: `Pixel_10_Pro_XL`, Android API 37, `arm64-v8a`; mevcut AVD korundu.
- Sanallaştırma: Android Emulator Hypervisor Framework (`emulator -accel-check` başarılı).
- Emülatör: 37.2.13.
- Oyun test çözünürlüğü: 720×1600, density 320.
- Başlatma: `emulator @Pixel_10_Pro_XL -gpu host -no-snapshot-load -no-audio -no-boot-anim`.
- Doğrulama: emulator çıktısı `Vulkan:'host' GLES:'host'`; SurfaceFlinger renderer `Google (Apple), Android Emulator OpenGL ES Translator (Apple M2 Max)`, OpenGL ES 3.0 / Metal 4.1.
- Emulator API 37 ayrıca OpenGL host yolunun GLES 3.1 isteyen sistem imajı için uyarı verdi ve macOS'ta OpenGL host desteğinin deprecated olduğunu bildirdi. Buna rağmen oyun bu yapılandırmada açıldı; bu uyarı ve fiziksel cihaz QA eksikliği nedeniyle emülatör sonucu genel cihaz uyumluluğu garantisi değildir.
- Yazılım karşılaştırması: önceki otomatik seçim kaydında ANGLE/SwiftShader ve yaklaşık 1 FPS vardı. Bu, fiziksel cihaz ölçümü değildir.

`-gpu host` emülatörün host GPU yolunu seçer; Android emülatörü fiziksel Android GPU testi yerine geçmez. Apple Silicon'da host render yolu Mac GPU/Metal üzerinden sunulur. Kaynak: [Android Emulator donanım hızlandırması](https://developer.android.com/studio/run/emulator-acceleration), [emülatör grafik hızlandırması](https://developer.android.com/studio/run/emulator#accel-graphics).

## Tekrar başlatma

```sh
emulator @Pixel_10_Pro_XL -gpu host
```

Eski AVD silinmedi veya yeniden yaratılmadı. Host modu bu QA oturumu için komut satırından açıkça seçildi.
