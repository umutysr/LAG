# Android QA Çalıştırma

1. Emulatorun `emulator-5554` olarak bağlı, ARM64 ve GPU host renderer ile açık olduğunu doğrulayın (`adb devices`, `adb shell getprop ro.product.cpu.abi`, `adb shell dumpsys SurfaceFlinger`).
2. Stage QA APK'sı `stage_04_6_android_qa.tscn` sahnesini gerçek `main.tscn` oyununa child olarak yükler. Seed 43043; yalnız test ortamında saldırı hedefi ve kontrol paneli kurar.
3. `.venv` kurulum: `python3 -m venv tools/qa/.venv && tools/qa/.venv/bin/pip install -r tools/qa/requirements.txt`.
4. Tam çalıştırma: `tools/qa/.venv/bin/python tools/qa/run_android_qa.py --apk /tmp/LAG_04_6_QA.apk --matrix --matrix-limit 480 --duration 600 --out REVIEW/stage_04_6`.
5. Her satır bir fiziksel Android `input tap` saldırısıdır. Başarı; yön klibi, bir adet `QA_DAMAGE` olayı ve saldırı sonrası idle durumunun birlikte görülmesini gerektirir.
6. QA APK'sı ayrı `com.umutyasar.lag.stage046qa` uygulamasıdır; production package veya normal kullanıcı menüsü içine QA butonu eklenmez.
7. Matris CSV'sindeki `FAIL`/`BLOCKED` satırları silinmemelidir. Yanlış dokunuş, test fikstürü yeri veya ADB sorunları nedenleriyle beraber tutulur.
