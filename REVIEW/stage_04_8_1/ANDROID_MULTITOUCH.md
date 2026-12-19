# Stage 04.8.1 — Android çoklu dokunma denemesi

Üretim uygulamasının kayıtlarını izole etmek için `com.umutyasar.lag.stage046qa` debug paketi kullanıldı. QA emülatörü Android 16, 900×1600 ekran, ARM64 host üzerinde çalıştı.

| Örnek | Oyuncu konumu | Tur | Dokunma sayacı | Yatay karo sayısı |
|---|---|---:|---:|---:|
| Başlangıç | (2544, 1040) | 17 | 12 | 10 |
| İlk pinch sonrası | (2544, 1040) | 17 | 12 | 10 |
| İkinci pinch sonrası | (2544, 1040) | 17 | 12 | 10 |

Sonuç: pinch denemelerinde istenmeyen oyuncu hareketi ve tur tüketimi görülmedi. Ancak emülatörün `adb emu event send` enjeksiyonu iki eşzamanlı Android pointer olayını Godot’a iletmedi; zoom değişmedi ve dolayısıyla pinch yakınlaştırmasının çalıştığı doğrulanamadı. `sendevent` ile doğrudan `/dev/input/event*` yazımı bu emülatörün SELinux politikasında `Permission denied` döndürdü; emülatör root erişimi sağlamıyor. Ham durum ve başarısız doğrulama `MULTITOUCH_TEST.json` içinde saklandı.

Bu sonuç çoklu dokunmanın uygulamada çalışmadığını kanıtlamaz; yalnızca bu emülatörde gerçek pinch testi tamamlanamadı demektir. Tek dokunuşlu hareket akışı, pinch esnasında konum/tur değişmemesi ve zoom seviyesi değişimi ayrı metriklerle izlenmiştir.
