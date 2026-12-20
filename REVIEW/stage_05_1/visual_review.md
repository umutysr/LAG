# Stage 05.1 — Görsel inceleme

## İncelenen materyal

`reference.png`, sağlanan `01_Mahzen.png` kaynağının birebir kopyasıdır. `actual_android.png` ve `room_without_hud.png` Android emülatöründen, 720×1600 çözünürlükte alınmıştır. `reference_vs_actual.png` aynı ekran yüksekliğinde yan yana karşılaştırmadır.

## Uygulanan düzeltmeler

- Birinci kat için 16×22 hücreli özel landmark odası eklendi; diğer 13 odalı üretim grafiği korundu.
- Yüksek çözünürlüklü bağımsız heykel, hücre kapısı, lahit, kan izi, su birikintisi, yosun ve meşale varlıkları eklendi.
- Yeni oyun başlangıç noktası alt orta koridora taşındı; gerçek Android kadrajında heykel ve kapı artık görünür. Devam kayıtlarının konumu korunur.
- Zemin görselleri 128×128 kaynaklarla TileMapLayer üzerinde döşeniyor; dev tek parça harita dokusu üretilmiyor.
- Duvar çizimi hücre komşuluğuna göre yürütülüyor; landmark alanlarına ışık occluder'ları ve üç farklı renk sıcaklığında ışık eklendi.
- Beş alt eylem simgesi yeni ayrı kaynaklarla değiştirildi.

## Görsel kabul kontrolü

Landmark'lar artık portre kadrajında yer alsa da referans ile Android görüntüsü arasındaki farklar belirgin: kadrajın harita dışı bölgelerinde açık gri boşluklar kalıyor; lahit üst HUD altında kısmen kesiliyor; referanstaki kemer, yıpranmış duvar kenarları, geniş turkuaz ışık huzmesi ve zemine yayılan sıcak yansımalar yeterince temsil edilmiyor. Zemin taşı da referanstaki düzensiz, ince derzli döşemeden daha tekrarlı görünüyor.

Bu nedenle işlevsel düzenlemeler ve yeni kaynak varlıklar mevcut olsa da Stage 05.1 görsel kabul kriteri tamamlanmış sayılmıyor. Karşılaştırma kalan eksikleri açıkça gösteriyor.
