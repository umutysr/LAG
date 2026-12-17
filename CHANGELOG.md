# Değişiklik günlüğü

## 2026-12-16 — Final revision (kısmi)
- Yeni hero sprite kareleri runtime'a bağlandı; kamera takipli seeded çok odalı dungeon, A* dokunarak yürüme eklendi.
- Inventory koyu taş/altın görseli, dungeon fog/light ve ambience eklendi.
- 1000 seed harita testi ve temel combat smoke testi başarılı.
- Tam 30 floor/boss/biome oyunu veya release APK değildir; kapsam `NEXT_TASK.md` içindedir.

- 2026-12-16: Proje iskeleti, art direction konseptleri ve ilk Forgotten Dungeon oynanabilir oda başlatıldı.

## Ekipman ve rastgele ilerleme temeli
- Filtre uygulanmayan deterministic run seed ile 40 aktif/80 pasif başlangıç seçimi; tüm 3.200 eşleşme seed sweep'inde görüldü.
- Boş başlangıç gear, equipment tags requirement service, save/load çekirdeği, loot probability service ve 25 instance inventory prototipi eklendi.
- 12 özgün equipment icon sample üretildi; emülatör APK ve UI gözden geçirildi.
- 200 item definition kapsamı içerik kalitesi/onaylı artwork ile henüz tamamlanmış değildir.

## 2026-12-16 — Animation Bible integration (partial)
- Added source bible profiles for 40 active/80 passive stable IDs and all 600 stage motifs.
- Added 40 generated active key poses, five active level variants each and 120 original offline WAV cues.
- Connected active ability level pose, authored event timing, equipment guard and ability-specific cue to runtime; added asset validation and REVIEW matrix/contact sheets.
- Rebuilt and installed updated Android debug APK. Passive runtime stage effects and distinct mechanics for every ability remain incomplete.
# 2026-12-17 — Animation runtime coverage (partial)
- Aktif yetenek klibi zamanlaması beş ayrı faza ayrıldı; temas anına göre rüzgâr ve toparlanma süreleri düzeltildi. Android yön animasyonunda eksik doğu klibi mevcut yöne eşlendi.
- 40 aktif × 5 seviye için 1000 faz denetimi ve 80 pasif × 5 motif için 400 sahne içi kontrol eklendi.
- Yeni debug APK imzalandı, emülatöre kuruldu; uygulama menüsü ve süreç logu kontrol edildi. Ayrı yetenek mekaniği ve Android ses incelemesi hâlâ eksik.
