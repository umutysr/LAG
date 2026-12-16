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
