# Test sonuçları

## Otomatik regresyon

`./test.sh` başarılı tamamlandı:

- Animasyon varlık doğrulaması.
- Smoke: aksiyon klibi locomotion tarafından ezilmiyor; yakın saldırı alanı düğümü kaldırılmış; son dokunuş komutu; kaçış adımı.
- Dokunarak gezinme.
- 40 aktif / 80 pasif yetenek varlık kapsamı.
- Hero yönlü klip kapsamı.
- 1000 seed zindan üretimi.
- Kalıcı düşman nüfusu.
- Silah menzili, LOS ve mermi teması.
- Sıra sistemi.

Smoke ve bazı entegrasyon testleri çıkışta daha önce var olan ObjectDB/resource kullanım uyarılarını verdi; PASS sonucunu değiştirmedi, kaynak sızıntısı ayrı çözülmedi.

## Emülatör

API 37 ARM64, M2 Max host GPU emülatörü gerçek dokunma enjeksiyonlarıyla açıldı. Unarmed doğu saldırısı, saldırı sırasında kaçış/zemin emri, düşman hedefini değiştirme ve yay attack klibi gözlendi. Görüntüler ve kayıtlar aynı QA uygulamasının gerçek Godot oyun sahnesinden alındı.

Emülatör kare hızı sahne ve anda yaklaşık 14–45 FPS arasında değişti; bu fiziksel cihaz ölçümü değildir.

## Kısmi / yapılmayanlar

- İstenen 12 Android senaryosunun tamamı manuel uygulanmadı.
- 50 ayrı yürüme/saldırı geçişi emülatörde yapılmadı; otomatik testte kilitli klip üzerine 50 locomotion güncellemesi çağrıldı.
- Sekiz yönün tamamında ayrı Android saldırı kaydı alınmadı. Kod smoke testi altı saldırı profili × sekiz yönlü klip varlığını doğrular; Android görüntü örnekleri doğu ve güneydoğudur.
- Kılıç, hançer ve ağır silah saldırılarının emülatör doğrulaması tamamlanmadı. Yay ve silahsız saldırı örnekleri mevcut.
- 30 saniye tekrar saldırmama, duvar arkasında saldırı ve üç düşman arasından kaçış senaryoları bu aşamada Android'de uçtan uca tekrar edilmedi.

Üretim paketi `LAG_04_5_CombatFix.apk` Godot Android Debug preset ile üretildi; `apksigner verify --verbose` v2/v3 doğrulamasını geçti. Aynı APK API 37 emülatörüne kuruldu ve gerçek ana menü görüntüsü `production_launch.png` olarak alındı.
