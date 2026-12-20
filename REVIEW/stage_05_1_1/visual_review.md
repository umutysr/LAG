# L.A.G. 05.1.1 — 1. Kat Görsel İncelemesi

## Kapsam

Yalnızca 1. katın zemin, duvar, güvenli başlangıç odası ve ilk oda çevre sunumu güncellendi. Katın 14 odalı bağlantılı üretimi korunuyor. Eski mahzenin büyük gerçekçi çizimleri oyun içinden çıkarıldı; diğer katların görselleri değiştirilmedi.

## Android üzerinde gözlem

- [Önce/sonra Android görüntüsü](before_after_android.png): önceki bulanık ve büyük ölçekli zemin karoları, 32 mantıksal pikselde çizilen yeni atlasla değişti.
- [Gerçek Android oyun görüntüsü](android_floor_01.png): zemin, oyuncu, düşman, eşya, ışık lekeleri ve oda dışındaki siyah boşluk aynı canlı sahnede incelendi.
- Zemin atlası 128×128 pikseldir; TileSet bölgesi ve mantıksal hücre 32×32 olarak doğrulandı. Tek atlas kaynağı TileMapLayer üzerinde kullanılıyor.
- Duvarlar komşu açık hücrelerden üretilen 32 piksellik bağlı kenar modülleriyle çiziliyor; kenar ve koridor bitişleri Android sahnesinde incelendi.
- Ekran dışındaki alan #020305 siyahıdır. Karo dışındaki açık gri yüzey görünmüyor.
- Tekrarlayan koordinat deseni kaldırıldı. Tohumla tekrarlanabilir seçim, aynı karonun yatay/dikey komşularda yinelenmesini engelliyor.
- Meşale ve küçük oda süsleri ayrı piksel atlasında; büyük sinematik dekorlar F1 oyun paketinden çıkarıldı.

## Sınırlar

Kompakt karo yaklaşımı görsel olarak daha okunaklı ve daha hafif. Bu teslimat birinci kat içindir; diğer katların sanatına geçilmedi. Ölçülen ortalama FPS 60 civarında olsa da P95 kare süresi 16,67 ms hedefini az miktarda aşıyor; bu durum performans raporunda saklanmadan belirtilmiştir.
