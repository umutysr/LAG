# Android hareket ve kaçış sonuçları

Gerçek Android emülatörü (`emulator-5554`, ARM64, GPU host), production `main.tscn` sahnesi QA sarmalayıcısı içinde ve gerçek `adb shell input tap` dokunuşlarıyla çalıştırıldı. İstenen **280 testin tamamı PASS**; duvar arkası senaryosunda başlangıç konumlarının tümünü benzersiz yapmak için bir ek tekrar çalıştırıldı. Teslim matrisinde **281/281 PASS**, FAIL 0, BLOCKED 0 bulunuyor (13 senaryo 20'şer, duvar arkası 21). Her satırda fixture, başlangıç koordinatı, dokunma, beklenen/gerçek davranış, animasyon, hedef ve tur sayısı saklıdır. Her senaryoda en az 20 farklı geçerli başlangıç konumu kullanıldı.

| Senaryo | Tekrar | Sonuç |
|---|---:|---|
| Saldırı sürerken kaçış | 20 | 20/20 PASS |
| Yaklaşırken kaçış | 20 | 20/20 PASS |
| Hedef değiştirme | 20 | 20/20 PASS |
| Üç düşman arasından kaçış | 20 | 20/20 PASS |
| Hızlı art arda dokunma | 20 | 20/20 PASS |
| Düşmanın hedef karoyu işgal etmesi | 20 | 20/20 PASS |
| Yaklaşırken hedef düşmanın ölmesi | 20 | 20/20 PASS |
| Duvar arkasındaki düşmanı seçme | 21 | 21/21 PASS |
| Yürüyüşten saldırıya geçiş | 20 | 20/20 PASS |
| Saldırıdan yürüyüşe geçiş | 20 | 20/20 PASS |
| Dar koridorda geri çekilme | 20 | 20/20 PASS |
| Menzilli saldırı sonrası kaçış | 20 | 20/20 PASS |
| Eşya yakınında düşman seçimi | 20 | 20/20 PASS |
| Otomatik yürüyüşü iptal etme | 20 | 20/20 PASS |

İstenen 280 test gerçek Android dokunma girişiyle son kaynakta çalıştırıldı. Başarılı 976 Stage 04.6 senaryosu bu aşamada çalıştırılmadı. Birinci koşuda duvar arkası hedeflemenin 12. tekrarı, QA sahne kurucusunun seçtiği geçerli konumdan erişilebilir LOS-engelli hedef bulamaması nedeniyle BLOCKED oldu. Kurucu, alternatif geçerli harita başlangıçlarını deneyerek düzeltildi. Sonraki tam koşuda 280 test geçti; duvar arkası senaryosunda bir başlangıç çakıştığı için 21. ek tekrar yapıldı. Sonuç: 20 benzersiz başlangıçta 21/21 PASS.

Klipler `gameplay_movement_01_07.mp4` ve `gameplay_movement_08_14.mp4` gerçek Android ekran kaydıdır. Ekran görüntüleri `movement_sample_*.png` ve `production_apk_start.png` dosyalarındadır.

Test matrisi: [`MOVEMENT_MATRIX.csv`](MOVEMENT_MATRIX.csv).
