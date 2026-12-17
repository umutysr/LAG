# Aşama 03 — Savaş ve hedefleme doğrulaması

Godot 4.7.2, macOS Apple Silicon üzerinde doğrulandı. Otomatik testler gerçek Godot işlem/fizik döngüsünü çalıştırdı; menzil ölçümleri `RANGE_RESULTS.csv` dosyasına yazıldı.

## Sonuçlar

- Temel silah profilleri: silahsız 1 karo, hançer 1,3, kılıç 1,8, büyük kılıç 2,3, asa 7 ve yay 10 karo.
- Hedef seçimi: görünür yaşayan düşmana dokunma, yakın hedef tercihi, hedef işareti değiştirme ve ölümde otomatik saldırıyı durdurma geçti.
- Menzilli yaklaşma: 15 karo uzaktaki yay hedefinde yaklaşık beş karo yaklaşma; menzil içindeki yedi karo hedefinde yerinde kalma; 12 karo asa hedefinde uygun menzilde durma ve gerçek mermiyle vurma geçti.
- Savaş doğrulaması: duvar görüş hattı, hazırlık sırasında duvar arkasına geçiş, okun duvara çarpması, atış anında hasar verilmemesi, tek merminin tek temas hasarı, kuşanılmamış silahın etkisiz kalması, silah çıkarılınca silahsız profile dönüş, istatistik değişimi, duraklatma ve kat geçişinde hedef/mermi temizliği geçti.
- Gerileme testleri: joystick'siz dokunarak gezinme; kalıcı düşman nüfusu ve gerçek zamanlayıcı/fizik döngüsünde 60 saniye simülasyonu geçti.
- Genel doğrulama: animasyon runtime testleri ve 1000 seed zindan üretim testleri geçti.
- Gerçek sahne kayıtları: `melee_combat.mp4`, `bow_combat.mp4`, `magic_combat.mp4`, `wall_collision.mp4`; hedef seçimi karesi `target_selection.png`.
- Android doğrulaması: APK `emulator-5554` üzerine güncelleme kurulumuyla yüklendi, başlatıldı ve ana menü ekranda doğrulandı (`android_start.png`). Android emülatöründe oyun içi dokunma/savaş senaryosu çalıştırılmadı; bu akışlar Godot masaüstü gerçek oyun döngüsünde doğrulandı.

## Menzil ölçümü

| Senaryo | Başlangıç | Bitiş | Oyuncunun hareketi |
|---|---:|---:|---:|
| Silahsız, hedef 5 karo uzakta | 160 px | 46,0 px | 114,0 px |
| Yay, hedef 15 karo uzakta | 480 px | 330,5 px | 149,5 px |
| Asa, hedef 12 karo uzakta | 384 px | 232,2 px | 151,8 px |

Ölçümler testin seçtiği açık koridor ve gerçek karakter pozisyonları içindir; hedef yarıçapı menzil sonlandırmasına dahil edilir.

## Kapsam notları

Bu aşamada temel saldırı, hedefleme ve mermi sistemi doğrulandı. Fiziksel Android cihazda dokunmatik test bu rapora dahil değildir; Android APK/emülatör doğrulaması ayrıca build aşamasında kaydedilecektir. Test çalıştırmalarında Godot kapanışta bazı `ObjectDB`/resource sızıntı uyarıları verdi; testlerin assertions sonuçları başarılıdır.
