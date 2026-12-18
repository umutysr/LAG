# Stage 04.6 Otomasyon Rehberi

- Android QA için `tools/qa/requirements.txt` paketlerini `tools/qa/.venv` içine kurun.
- Gerçek oyun sahnesini içeren debug QA APK'sını `res://tests/stage_04_6_android_qa.tscn` başlangıç sahnesi ve `com.umutyasar.lag.stage046qa` paket adıyla dışa aktarın. Bu sahne yalnızca QA APK'sında kullanılır.
- Emülatör: `emulator-5554`, 720×1600 ekran, Android ARM64 AVD ve GPU host.
- Silah/yön matrisi: `tools/qa/.venv/bin/python tools/qa/run_android_qa.py --apk <qa.apk> --matrix --matrix-limit 480 --duration 600 --out REVIEW/stage_04_6`.
- Kısa kalibrasyon: aynı komuta `--matrix-limit 16 --duration 0` verin.
- PNG yakalama eksik/truncated karelerde beş kez yeniden denenir. Yön dokunuşları emülatör ekran görüntüsünde ölçülmüş düğme merkezlerine gönderilir.
- Test koşusu gerçek ADB `input tap` olayları, Android `screenrecord`, `logcat` ve Godot QA telemetrisi kullanır.
- Godot masaüstü regresyonları: `./test.sh`; otomasyon yardımcıları: `tools/qa/.venv/bin/python -m pytest tools/qa -q`.
- Calm idle kaynak kontrolü: `tools/qa/.venv/bin/python tools/animation/validate_calm_idle.py`. Bu test alfa siluetinin, uzuvların ve ayakların sabit kaldığını, göğüs/örtü/göz piksel değişimlerinin sınır içinde olduğunu doğrular.
- Android idle yön matrisi: `tools/qa/.venv/bin/python tools/qa/run_android_idle_qa.py`; QA paketini öne alır, eski logları temizler, 8 yönü silahsız ve kılıçlı durumda gerçek ADB dokunuşuyla kontrol edip `IDLE_ANDROID_MATRIX.csv` ve ekran görüntülerini üretir. QA yön dokunuşları tur tüketmez.
- Production bekleme kaydı `production_idle.mp4` QA kontrollerini içermez. `MOVEMENT_REPETITIONS.csv`, Android'de 20 tekrar yapılmayan hareket senaryolarını ayrı ve dürüstçe listeler.
- Production APK için QA harness başlangıç sahnesi/paketi kullanılmaz; test sahnesindeki deneme kontrolleri production arayüzüne eklenmez.
