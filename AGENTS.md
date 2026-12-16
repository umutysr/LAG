# L.A.G. proje kuralları

- Godot 4.x ve statik tipli GDScript kullan.
- Türkçe birincil, İngilizce ikincil dildir.
- 9:16 dikey, çevrimdışı, 2D ve mobil uyumlu tasarla.
- Oyuncu, düşman, zemin ve tehlikeler değer/renk ile ayrışmalı.
- Piksel dokular nearest filtrelenir; kamera piksel kaymasını önler.
- Oynanış varlıklarını konseptlerden ayrı tut; kullanılan kaynak ve dönüşümleri `reports/Asset_Provenance.md` içinde kaydet.
- Değişiklikleri küçük, doğrulanabilir kilometre taşlarında tut; mevcut davranışı koru.
- Üretilmemiş özellikleri tamamlanmış diye bildirme. Her oturum sonunda PROGRESS ve NEXT_TASK güncellenir.

- Run başına aktif/pasif yetenek seed ile bağımsız seçilir; uyum ağırlığı veya bedelsiz yeniden seçim ekleme.
- Başlangıç ekipmanı yoktur; temel yakın dövüş silahsız çalışır. Ekipman bağımlılıklarını `EquipmentRules` üzerinden doğrula.
- Eşya tanımı ile eşya instance kimliğini ayır; tekil ikon/lore tamamlanmadan üretim kataloğu sayma.
- Onaylı zindan arka planına dokunma.
- Son görsel revizyonda yeni hero karelerinin çalışan sahne tarafından gerçekten kullanıldığını ve Android APK'da göründüğünü doğrula; görsel dosyası üretmek tek başına tamamlanma değildir.
- Normal bir kat tek odalı test alanına düşemez. Harita üretiminde deterministik seed, bağlı odalar ve doğrulanmış yürüme rotaları zorunludur.
- Görsel/oynanış kapsamı kısmi ise APK'yı tam oyun veya release adayı diye adlandırma; raporlarda emülatör, donanım ve gerçek test kapsamını açıkça yaz.

## Animation Bible rules

- `ANIMATION_BIBLE.md` is the source of truth for ability animation names, timing, triggers, sounds and visual progression.
- Preserve the existing catalog IDs and saved ability references. Map Bible R01–R10 to project A01–A10 and RP01–RP20 to AP01–AP20 only in the profile-generation layer.
- Do not mark profile metadata or generated files as completed runtime animation. Keep runtime, per-ability verification and passive trigger coverage separately reported in `REVIEW/ABILITY_ANIMATION_MATRIX.md`.
- Active hit/effect resolution must happen at the authored animation event and must re-check equipment requirements.
