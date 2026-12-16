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
