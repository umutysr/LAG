# Stage 04.8.1 — Canlı karakter görünümü

Idle, walk ve attack kareleri aynı Android oyun oturumundan, aynı 10 karo kamera ayarı ve 900×1600 ekran oranında kaydedildi. Kaynak statik PNG değil, uygulamanın canlı Hero V3 sprite animasyonudur.

| Durum | Merkez ROI’de görünen kırmızı alan yüksekliği | Kırmızı piksel sayısı |
|---|---:|---:|
| Idle | 81 px | 1.827 |
| Walk | 67 px | 1.698 |
| Attack | 76 px | 4.606 |

Ham ölçüm `CHARACTER_LIVE_SCALE.csv`, yan yana ekranlar `CHARACTER_POSE_COMPARISON.png` içinde. Bu otomatik metrik pelerinin kırmızı görünür alanını izler; baş, omuz, bacak veya ayak pivotunu ayrı segmente etmediği için anatomik ölçek sabitliğinin tek başına kanıtı değildir. Farklı pozlar arasında %17’ye varan kırmızı siluet yüksekliği değişimi ölçüldü; yürüme pozu karakterin hareketli karelerinden alınmıştır. Bu aşamada sprite atlası değiştirilmedi.
