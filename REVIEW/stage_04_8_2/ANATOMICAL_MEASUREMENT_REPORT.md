# Hero V3 anatomik ölçüm raporu

Baz: `13356182ab1202c20946a177852f235298d49618`. Alfa eşiği: >100. CSV'de idle_calm, walk ve run için 8 yön × 12 kare × önce/sonra toplam **576 kayıt** vardır (288 farklı kaynak kare).

## Görünür anatomi ölçeği

Alfa eşiği >100 ile ölçülen değerler piksel olarak min / ortalama / max biçimindedir. Baş, omuz, bel, kol, bacak ve ayak pozları 8 yönlü temas sayfalarında kare kare görsel olarak incelendi. Düzeltme tüm karaktere uygulanan tek, uniform kaynak ölçeğidir; ayrı anatomi parçaları esnetilmedi.

| Klip | Önceki görünür yükseklik | Düzeltilmiş görünür yükseklik | Ortalamadaki fark |
|---|---:|---:|---:|
| idle_calm | 74 / 74.6 / 76 | 74 / 74.6 / 76 | +0.00% |
| walk | 65 / 67.9 / 71 | 72 / 74.9 / 78 | +10.30% |
| run | 64 / 67.9 / 70 | 70 / 74.8 / 77 | +10.29% |

## Düzeltme ve anatomik referans

- Idle referansı yön bazında 74–76 px. Walk/run kaynakları artık her yön sayfasına bir kez uygulanan uniform ölçekle 75 px medyana hedeflenir; kareye özel bounding-box ölçeği yoktur.
- Bütün kareler 96×96 canvas ve (48,92) ayak pivotunda kalır. Mevcut sprite root scale ve attachment noktaları değiştirilmedi.
- Baş/kapüşon, omuz, bel, kol ve bacaklar aynı uniform ölçekle büyür. Idle ile hareket arasındaki ortalama görünür yükseklik farkı yaklaşık %0.3'e indi; pozlar kare başına yeniden boyutlandırılmadı.
- Diz bükülmesi, gövde ağırlık aktarımı, pelerin salınımı ve adım fazları özgün kaynak pozlarında korunur. Ekipman bağlantı noktaları ve sprite root scale değişmedi.
- Kaynak CSV'sinde kare kare alpha bbox, pivot temas noktası ve anatomik bant proxy ölçümleri yer alır; bant proxy'leri pelerin/pixel pose değişiminden etkilenir ve boyut düzeltme girdisi değildir.

![](character_before_after.png)
