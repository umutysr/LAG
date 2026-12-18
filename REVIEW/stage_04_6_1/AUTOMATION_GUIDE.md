# Stage 04.6.1 tekrar çalıştırma

1. Emülatörü açıp `adb devices -l` ile `emulator-5554` durumunun `device` olduğunu doğrula.
2. QA paketini üret: `tools/qa/.venv/bin/python tools/qa/build_stage_04_6_1_qa.py --output /tmp/LAG_04_6_1_QA.apk`.
3. Tam yeni hareket matrisi: `tools/qa/.venv/bin/python tools/qa/run_android_qa.py --apk /tmp/LAG_04_6_1_QA.apk --movement-matrix --movement-repeats 20 --movement-scenario-limit 14 --restart-every 14 --out REVIEW/stage_04_6_1`.
4. Yalnız eksik/başarısız satırları sürdürmek için `--resume` ekle. Bu seçenek önceki PASS satırlarını korur.

Runner gerçek `adb shell input tap` olayları gönderir. Kontroller `stage_04_6_android_qa.tscn` debug sarmalayıcısını ve üretim `main.tscn` oyun sahnesini kullanır; test düşmanları/başlangıç konumları yalnız debug QA sahnesinde hazırlanır. QA dışa aktarımı geçici olarak proje ana sahnesini QA wrapper'a çevirir, export ayarlarını `finally` bloğunda geri yükler ve ayrı `com.umutyasar.lag.stage046qa` paket kimliği kullanır. Production APK ana sahnesi ve paket kimliği QA wrapper'dan ayrıdır.

Ölçülen gerçek dokunmalar, fixture konumları, oyun koordinatı, düşman kimlikleri/HP, hedef, animasyon, tur ve sonuç `MOVEMENT_MATRIX.csv` içindedir. Android ekran kayıtları iki MP4 dosyası olarak yazılır. Hareket testi komutları sırasız veya sanal joystick kullanmadan yürütülür.
