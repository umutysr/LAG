# Android derleme raporu

- Godot 4.7.2 stable, 64-bit ARM Android debug APK dışa aktardı ve imzalama doğrulaması geçti.
- Paket: `com.umutyasar.lag`; uygulama adı: `L.A.G.`; sürüm 0.1.0; dikey; hedef ABI arm64-v8a; dışa aktarılan manifest targetSdk 36.
- `builds/android/LAG_Debug.apk` ve `builds/android/LAG_Vertical_Slice.apk` üretildi. Debug imzası makinedeki Godot test anahtarını kullanır.
- Pixel_10_Pro_XL API 37 Android emülatöründe kurulum ve açılış geçti. Fiziksel cihaz yok. Release keystore bulunmadığından release APK/AAB üretilmedi.
