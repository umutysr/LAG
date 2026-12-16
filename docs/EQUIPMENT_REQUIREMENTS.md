# Ekipman gereksinimleri

Yetenekler, `game/resources/catalogs/{active,passive}_abilities.json` içindeki etiket ve `requirement_mode` alanlarıyla tanımlanır. `EquipmentRules` koşulları yalnızca kuşanılmış eşya tanımlarından hesaplar; çantadaki eşya koşulu karşılamaz. Aktivasyonun ön kontrolü `can_activate` içinden yapılır.

Başlangıç silah ve zırh yuvaları boştur. Temel kombonun hasarı silahsız uygulanır. Uygunsuz kuşanma durumu yeteneği sahiplikten çıkarmaz; seviye verisi saklanır. Okçu yetenekleri `bow`; büyücü gerektirenleri `staff`, `grimoire` veya `magical_focus`; suikastçı yetenekleri `assassin_weapon`; savaşçı gerektirenleri `melee`/`heavy_melee` etiketlerini kullanır.

Kapsam notu: 80 pasif için başlangıç gereksinim sınıflaması veri dosyasındadır; koşullu pasiflerin gerçek efektleri henüz tamamlanmamıştır. Envanterdeki kuşanma kuralları prototip düzeyindedir.
