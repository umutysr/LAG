# Sonraki render özellikleri için ölçüm bütçesi

60 FPS için toplam kare bütçesi 16.67 ms, 30 FPS için 33.33 ms'dir. Ölçülen host-GPU AVD'nin erken kararlı örneklerinde CPU process 6.8–10.3 ms olsa da yoğun QA oturumundaki sıçramalar 30–175 ms'ye ulaştı ve FPS 28–46 arasında değişti. GPU frame-time ölçümü mevcut araç zincirinde alınamadı; texture belleği yaklaşık 141.5 MiB, draw calls 72 idi.

Bu nedenle dinamik ışık, sis, su shader'ı, gölge veya yoğun çevre parçacıkları için doğrulanmış boş GPU bütçesi iddia edilemiyor. Fiziksel cihazda profil çıkarılmadan efekt bütçesi belirlenmemeli. Hedef 60 FPS'de 16.67 ms toplam sınır; mevcut kararsız örneklerde ek GPU efektlerine ayrılabilecek güvenilir bir pay yoktur. Değerlendirme için GPU profiler destekli fiziksel cihaz ve her grafik kalitesi kademesinde karşılaştırmalı ölçüm gereklidir.
