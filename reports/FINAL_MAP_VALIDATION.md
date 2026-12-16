# Final harita doğrulaması — 2026-12-16

`game/tests/dungeon_generation_test.gd` 1000 deterministik seed çalıştırdı.

- Seed başına oda: 14
- Testte koşul: en az 2 ek corridor loop
- Trap rune hücresi: 7; ilk spawn merkezinden uzaklık kontrolü
- Testte: carved floor hücreleri bağlı, A* rota noktaları walkable
- İlk tile map: 100×100 tile, 32 px tile; oda boyutları viewport'u daha iyi doldurması için 17–20 tile aralığında. 128×128 denemesi Android açılış çizimini geciktirdiği için geri alındı.
- Gerçek runtime: kamera takipli, dokunmatik A* hareket ve baked map texture

Bu testler **üretici grafiğinin/erişilebilirliğin** doğrulamasıdır. 8–15 dakikalık kat süresi, 25–50 düşman, gerçek trap hasarı/kaçınma, secret room, farklı oda şablonları veya otuz katın tümü test edilmiş değildir. Görsel overview çıktıları talep edilen floor 1/2/5/10/20/30 kapsamına henüz üretilmemiştir.
