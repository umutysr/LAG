# Stage 04.6 — Bellek ve kaynak kontrolü

- Android QA'da 20 sahne yaşam döngüsü döngüsü çalıştırıldı.
- Döngü içi Godot statik bellek: 52,067–52,370 MiB; yaklaşık 0,303 MiB aralık.
- Döngü içi node sayısı 33; Godot object sayısı 2912–2915 arasında kaldı.
- Ön/son aktif sahne ölçümü 54,976 MiB / 88 node'dan 55,597 MiB / 125 node'a değişti. Sahne durumları aynı olmadığından 0,621 MiB fark tek başına sızıntı kanıtı değildir.
- Ses çalarlarını durdurup stream referanslarını bırakma düzeltildi.
- Headless smoke, tap navigation, turn ve idle testleri çıkışta hâlâ 2–4 ObjectDB ve 1–2 resource kullanım uyarısı üretebiliyor. Ayrıntılı `--verbose` çalıştırmada hangi nesnelerin kaldığı raporlanmadı; kök neden doğrulanmadı. Bu uyarı temizlendi olarak işaretlenmiyor.
- Android production/QA loglarında son çalıştırmada fatal exception, GDScript parse error veya kaynak yükleme hatası bulunmadı.
