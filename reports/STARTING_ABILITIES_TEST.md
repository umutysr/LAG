# Başlangıç yetenek test raporu

- Katalog sayısı: 40 aktif, 80 pasif.
- Tüm birleşimlerin çapraz ürün sayısı: 3.200.
- Sabit seed aynı aktif/pasif çiftini tekrar üretir.
- Seed 0–99.999 süpürmesinde 3.200/3.200 farklı çift gözlendi.
- Seçim öncesi uyumluluk filtresi/yeniden çekim yok; ekipman boş başlatılıyor.

Komut: `godot --headless --path game --script res://tests/progression_test.gd`
