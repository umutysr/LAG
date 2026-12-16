# Kurulum raporu

- macOS 27.3 arm64, Apple M2 Max (30 GPU çekirdeği), 32 GiB bellek, 585 GiB boş disk.
- Godot 4.7.2 stable, dışa aktarma şablonları 4.7.2.
- Java OpenJDK 17.0.21. Python 3.14.5, FFmpeg 9.1, ImageMagick 7.1.2, Git 2.54.
- Android SDK: platform 31, 34, 35, 36, 36.1, 37.0; build-tools 35.0.0/35.0.1/36.0.0/36.1.0; NDK 28.1/28.2; ADB mevcut.
- Godot android_sdk_path/java_sdk_path mevcut kullanıcı ayarlarında tanımlı. Ek kurulum yapılmadı.
- Apple Silicon ve Metal 4 mevcut; `metal` CLI için Xcode Metal Toolchain indirilmemiş.

Godot 4.7 resmi Android export rehberindeki JDK 17, platform/build-tools 35.x, NDK r28b ve CMake 3.10.2 gereksinimleriyle mevcut araçlar kontrol edildi: https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html
