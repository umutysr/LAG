# Stage 05.1 — Görsel inceleme

## İncelenen materyal

`reference.png`, sağlanan `01_Mahzen.png` kaynağının birebir kopyasıdır. `actual_android.png` ve `room_without_hud.png` Android emülatöründen, 720×1600 çözünürlükte alınmıştır. `reference_vs_actual.png` aynı ekran yüksekliğinde yan yana karşılaştırmadır.

## Uygulanan düzeltmeler

- Birinci kat için 16×22 hücreli özel landmark odası eklendi; diğer 13 odalı üretim grafiği korundu.
- Yüksek çözünürlüklü bağımsız heykel, hücre kapısı, lahit, kan izi, su birikintisi, yosun ve meşale varlıkları eklendi.
- Zemin görselleri 128×128 kaynaklarla TileMapLayer üzerinde döşeniyor; dev tek parça harita dokusu üretilmiyor.
- Duvar çizimi hücre komşuluğuna göre yürütülüyor; landmark alanlarına ışık occluder'ları ve üç farklı renk sıcaklığında ışık eklendi.
- Beş alt eylem simgesi yeni ayrı kaynaklarla değiştirildi.

## Görsel kabul kontrolü

Referans ile Android görüntüsü arasındaki ana farklar hâlâ belirgin: Android karesinde gözleri bağlı büyük kadın heykeli kadraja girmiyor; lahit üst HUD altında kesiliyor; odanın dış boşluklarında açık gri yüzeyler görünüyor; referanstaki kemer, yıpranmış duvar kenarları, geniş turkuaz ışık huzmesi ve çevreye yayılan sıcak yansımalar yeterince temsil edilmiyor. Zemin taşı da referanstaki düzensiz, ince derzli döşemeden daha tekrarlı görünüyor.

Bu nedenle işlevsel düzenlemeler ve yeni kaynak varlıklar mevcut olsa da Stage 05.1 görsel kabul kriteri tamamlanmış sayılmıyor. Karşılaştırma bu eksikleri açıkça gösteriyor.
