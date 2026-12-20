# Birinci Kat Piksel Varlıkları

| Asset | Boyut | Kullanım | Kaynak |
|---|---:|---|---|
| `floor_pixel_atlas.png` | 128×128 | 16 adet 32×32 mausoleum zemin karosu | Görsel üretim aracıyla oluşturulan tile sheet; `build_floor01_pixel_tiles.py` ile kesildi, 20 renk paletine indirildi, birleştirildi |
| `props_pixel_atlas.png` | 128×32 RGBA | Yosun, kırık urn, kemik yığını ve meşale sprite'ları (4×32×32) | Proje içi Pillow piksel çizimleri |
| `mausoleum_pixel_floor_source.png` | 1254×1254 | Normalize edilebilir kaynak sayfa | Üretim kaynağı; oyuna paketlenmez |

Ticari üçüncü taraf sanat veya ses örneği kullanılmadı. Görsel üretim kaynağı ve türetme scripti `art_source/produced/stage_05_1_1/` ve `tools/art/build_floor01_pixel_tiles.py` içindedir. Oyun içi import filtreleri piksel karolarında nearest-neighbor kullanır.
