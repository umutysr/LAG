# Android doğrulama sonuçları

| Kontrol | Sonuç |
|---|---|
| Android emülatörü / GPU | API 37 ARM64, Pixel dikey 9:20; Godot logu Apple M2 Max Metal host renderer'ını doğruladı |
| Üretim APK kurulumu | Başarılı; mevcut uygulamanın üzerine `adb install -r` |
| Menü açılışı | Başarılı; gerçek cihaz yüzeyi kaydı `main_menu_android.png` |
| Menü müziği | AudioFlinger üretim paketinde aktif tek audio track bildirdi; sesli kayıt shell screenrecord tarafından alınamadı |
| 8 yönlü canlı hareket | 8/8; her komşu hedef bir kare ve 1 tur; CSV mevcut |
| Walk/run başlangıç-duruş | 100/100 QA çevrimi başarılı; sekiz yön döndürüldü, root sabit, tur değişmedi, scale X/Y = 0.48 |
| APK imza doğrulama | `apksigner verify --verbose`: v2 ve v3 geçerli, tek imzalayan |
| Aktif kayıt | Devam et görünümüyle kayıtlı koşu bulundu; oyun başlatılmadı. Kurulum sonrası aktif kayıt JSON'u önceki JSON yedeğiyle geri yüklendi. |

Canlı Android kayıtları:

- `eight_direction_walk_android.mp4`
- `movement_start_stop_android.mp4`
- `movement_start_stop_slow_android.mp4` — ikinci hız, canlı hareket kaydından türetildi.

Görsel kayıtlarda sabit PNG'den video üretilmedi. Özel Android dosyaları ve ölçüm çıktıları bu klasördedir.
