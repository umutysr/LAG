# Stage 05 varlık envanteri

Altı ayrı ızgara/kat/boss referansı `art_source/references/stage_05/LAG_05/` altındadır. Kaynak materyali altı sahneye göre yeniden üretilmiş, referans PNG’leri arka plan olarak oyuna gömülmemiştir.

- Kaynak masterlar: `art_source/produced/stage_05/*_atlas_master.png`
- `asset_manifest.json`: her 4×4 sheet hücresinin kaynak, referans, boyutu, alfa aralığı ve hedef yolu
- `game/assets/environments/dungeon/stage05/{theme}/`: 8 zemin, 4 duvar modülü, 4 dekor öğesi
- `game/assets/abilities/icons/A01…A40.svg`: katalog kimliklerine bağlı aktif beceri ikonları
- `game/assets/ui/icons/`: iksir, envanter, silahsız saldırı
- `tools/art/build_stage05_assets.py`: kaynak atlasları bölüp 96 PNG’yi tekrar üretir
- `tools/art/generate_stage05_ability_icons.py`: 40 aktif beceri SVG ikonunu tekrar üretir
- `tools/art/requirements-stage05.txt`: atlas üretimi için Pillow aralığı

Katın odalarına yerleştirilmiş dekor statiktir; referanslardaki tüm öğeler henüz ayrı oyun varlığı değildir. Kat-özel animasyonlu su, zincir kafesleri, mum, sayfa/toz, mühür ve ortam ses katmanlarının çoğu henüz üretilmemiştir. Lisans/provenans kaydı: `reports/Asset_Provenance.md`; bu atlaslar proje için üretilmiştir.
