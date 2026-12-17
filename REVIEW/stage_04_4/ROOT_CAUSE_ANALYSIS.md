# Android beyaz ekranı: kök neden incelemesi

## Sonuç

İncelenen AVD, M2 Max ana makinede `-gpu auto` ile açıldığında Android emülatörünün ANGLE/SwiftShader yazılım yolunu seçiyordu. Önceki QA kaydındaki yaklaşık 1 FPS ve ilk açılışta uzun süre boş görünen görüntü bu yavaş render/ilk shader hazırlığıyla tutarlıydı. Bu incelemede beyaz ekranı açıklayan bir Godot script hatası, kaynak yükleme hatası, shader uyumsuzluğu, Android çökmesi veya OOM bulunmadı. Bu nedenle oyuna beyaz ekranı gizleyen bir gecikme/overlay eklenmedi.

Mevcut QA APK'sı aynı gerçek `main.tscn` oyun sahnesini yükledi. AVD `-gpu host` ile başlatıldıktan sonra açılış görüntüsü geldi; ilk soğuk açılışta shader/texture hazırlığı yaklaşık 10–16 saniye sürdü. Sonraki görüntülerde oyun sahnesi ve düşman render edildi. Logcat'te fatal exception, Godot script/parse hatası veya OOM görülmedi. Tek seferlik önbellekli shader yeniden derleme uyarısı açılışta kaydedildi.

Bu teşhis yalnızca bu M2 Max üzerindeki Android emülatöründe doğrulandı. Fiziksel Android cihazda doğrulanmadı. `qa_hardware_scene.png`, `qa_hardware_720.png` ve `android_runtime_qa.png` gerçek AVD yakalamalarıdır.

## Kök neden / düzeltme

- Render sorunu oyun sahnesinin açılmamasından değil, AVD'nin yazılım renderer'ı seçmesinden kaynaklanıyordu.
- Mevcut ARM64 AVD korunup host GPU ile çalıştırıldı; AVD silinmedi.
- Ölçüm sırasında ana döngüdeki tekrarlı dictionary tahsisi, gereksiz HUD güncellemeleri, her kare çizim invalidasyonu ve gereksiz ışık/tuzak/işaret güncellemeleri azaltıldı.
- İlk soğuk açılıştaki shader hazırlığı hâlâ gecikme oluşturabiliyor; kalıcı beyaz ekran olarak yeniden üretilemedi.

## Log taraması

QA oturumunda `SCRIPT ERROR`, parse error, fatal exception, `GL_OUT_OF_MEMORY` ve Android OOM eşleşmeleri kontrol edildi; ilgili hata bulunmadı. Shader cache miss/recompile uyarısı tekil ve ölümcül değildi.

Production APK'yı açarken ayrıca logcat'te boş kayıt yedeği için JSON parse hatası bulundu. Emulator'daki `lag_run_save.bak` dosyası sıfır bayttı, ana kayıt geçerliydi. `GameState._load_path()` artık boş fallback dosyasını parse etmiyor; geçerli ana kayıt ve eski kayıt göçü korunur.
