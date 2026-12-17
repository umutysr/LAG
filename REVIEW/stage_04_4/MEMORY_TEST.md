# Bellek ve sahne yaşam döngüsü

Gerçek Android AVD'de QA build'iyle 20 kez oyun sahnesi oluşturulup kapatıldı. Veriler `memory_cycles_android.csv` dosyasındadır.

- Boş test sahnesi static belleği: cycle 1'de 51.774 MiB, cycle 20'de 52.074 MiB (yaklaşık +0.30 MiB; monoton artış yok).
- Boş sahne object count: 2883'ten 2885'e; scene restore sonrasında 3069 olarak sabit.
- Ana sahneye döndükten sonra static memory: 54.640 → 55.310 MiB (yaklaşık +0.67 MiB; tek sonlu yükleme farkı).
- Android `dumpsys meminfo` test sonunda: native heap yaklaşık 95 MiB, PSS yaklaşık 170 MiB, RSS yaklaşık 305 MiB.
- OOM veya sürekli artan döngü ölçülmedi.

Ölçüm emülatör ölçümüdür; fiziksel cihaz RAM basıncını temsil etmez. `ObjectDB`/ses kaynağı uyarılarının tüm kök nedenleri kesin olarak izole edilmedi; sahne döngüsünde büyüyen nesne sayısı görülmediğinden uyarıların tamamen giderildiği iddia edilmiyor.
