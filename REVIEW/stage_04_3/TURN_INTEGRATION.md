# Tur sistemi entegrasyonu

- Temel saldırı bir `TurnManager` aksiyonuna bağlı kalır.
- Yakın saldırıda v3 klibin metadata temas karesi hasarı tek seferlik guard ile tetikler.
- Yay/asa mermisi bırakış karesinde çıkar; hasar gerçek mermi temasında çözülür.
- Tur yöneticisi aksiyon animasyonu/mermi tamamlanması sinyalini bekler; animasyon delta süresi ek aksiyon maliyeti oluşturmaz.
- Yetenek kimlikleri ve seviyeleri değişmedi. Tam-gövde hero_v2 yetenek karesi kaldırıldı; yetenek olayı v3 animasyon karesine bağlandı.
- V3 beden animasyonları, eski v2 tam sprite'a geri dönmez.
- Android kaynak dizin kontrolü `ResourceLoader.exists` olarak güncellendi; paketlenmiş içerik yolları Android'de dizin olarak görünmek zorunda değil.

Ayrıca 04.2 turn regression testi yeniden çalıştırılacak. Hızlı tekrarlı dokunma/çift aksiyon Android testinde kayıtla inceleniyor; tam test tablosu `TEST_RESULTS.md` içinde.
