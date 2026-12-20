# 05.1.1 Test Sonuçları

## Başarılı

- `./test.sh` — exit 0. Animasyon varlıkları, 8 yönlü hareket/saldırı, karo merkezleme 900/900, karakter geçişleri, 1000 seed oda bağlantısı, kalıcı düşman nüfusu, savaş/menzil/duvar görüş hattı, tur sistemi, kamera/zoom ve 1000 kat-tema sözleşmesi geçti.
- Görsel atlas sözleşmesi: 128×128 atlas, 32×32 TileSet bölgesi ve mantıksal karo boyutu, tüm açık hücrelerin atanması, satır/sütun içeren duvar anahtarı doğrulandı.
- `REVIEW/stage_05_1_1/gameplay_android_60s.mp4`: Android `screenrecord` kaydı, 720×1600, 60,008 saniye, 16 gerçek dokunma girdisi.
- Android debug QA APK'sında gerçek oyun sahnesiyle karo, sınır, nesne, karakter ve hareket incelendi.
- `LAG_05_1_VisualRebuild.apk` oluşturuldu, imzası `apksigner verify` ile doğrulandı, üretim paketine güncelleme olarak yüklendi ve Android emülatöründe başlatıldı. Üretim verisini silmek için `pm clear` çalıştırılmadı.
- Ekran dışı boşluklar siyah; oyun görüntüsünde açık gri alan yok.

## Düzeltilen regresyon doğrulamaları

- Oda ölçüsü küçültüldüğünde karo testi önceki tek büyük odada 100 test karo bulamıyordu. Aynı 100 karo/900 örnek şartı, bağlantılı odalardaki 100 farklı yürünebilir hücreye yayılarak korundu.
- Gerçek kat boyutlarıyla yapılan nüfus testi, yüksek katlarda sabit düşman bütçesinin bazı odalarda eksik kaldığını buldu. 1–5. katların nüfus sınırları aynı; 6+ katlarda oda başı kapasite 5'ten 6'ya çıkarıldı. Toplam kat düşmanı sayıları değişmedi.

## Uyarılar

Bazı bağımsız Godot test süreçleri kapanırken mevcut ObjectDB/Resource temizleme uyarıları yazdı; test komut dosyası exit 0 ile tamamlandı. `./test.sh` içinde işlevsel test hatası kalmadı.
