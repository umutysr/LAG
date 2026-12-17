# Görevler

| Durum | Görev |
|---|---|
| Tested | Makine, Godot ve Android araç zinciri doğrulaması |
| Tested | Özgün karakter/dungeon/düşman konseptleri ve simge |
| Tested | Android debug APK dışa aktarma, kurulum, açılış ve oynanış kaydı |
| Tested | İlk oda hareket, düşman üretimi/takip ve temel yakın dövüş |
| Tested | Android APK'da yeni kare tabanlı hero yürüyüş/saldırı animasyonları ve takip kamerası |
| Tested | 1000 seed için 14 odalı bağlı dungeon üretimi ve A* yürüme yolu |
| Tested | Beş kolonlu karanlık/gold inventory revizyonu, Android emülatör ekran görüntüsü |
| Implemented | 100×100 tile tabanlı oda/koridor katı, trap rünleri, hareketli şeffaf fog, torch flicker ve Forgotten Dungeon ambience loop |
| Tested | Saldırı tamponu, buz becerisi, hasar ve duraklat smoke testi |
| In progress | 8 yön için tam 12+ kare, koşu/başlama/durma/hasar/ölüm ve ekipman animasyonları; şu an kare sayısı/durumlar sınırlı |
| Implemented | 40/80 başlangıç katalogları, deterministik bağımsız çiftler ve ekipman gereksinim çekirdeği |
| Implemented | Save/autoload temeli, 25 slot prototip envanter ve 200 tanım kataloğu |
| In progress | Tam inventory UX, sahada ganimet akışı ve 200 item özgün ikon/metin |
| Pending | Boss akışı, gerçek trap gameplay, kat geçişi, sır/merchant/rest, fog of war/minimap ve hikaye sonu |
| Pending | Altı biyom, 30 oynanabilir kat, 6 boss ve tam progression |
| Pending | 40/80 yeteneklerin tam efektleri, 200 özgün item artwork/lore, envanter compare/sort/sell |
| Pending | Biyom başına ambience/SFX/music; mevcut yalnızca dungeon ambiyansı |
| Pending | Fiziksel Android cihazı performans, lifecycle ve ses doğrulaması |
| Tested | Animation Bible source parsing, stable ID mapping and 600 level-profile integrity |
| Tested | 40 unique active pose assets, 200 distinct active level pose files, 120 distinct WAV assets |
| Tested | W03 level-3 active pose, actual animation-time event and cue playback in Godot smoke test |
| Tested | All 40 active abilities × 5 levels through five runtime clip phases, event and unique cue (1000 phase checks) |
| Tested | All 80 passive dispatcher identities × 5 cumulative visual stages and unique cue (400 stage checks) |
| Tested | Android debug APK export/signature/install, menu and first-floor capture after the directional clip fix |
| In progress | Replace shared active prep/follow/recovery poses with per-ability authored body motion and implement Bible-specific hit areas, projectiles and environmental responses |
| In progress | Connect passive events to actual gameplay mechanics; synthetic dispatcher coverage passes but some natural trigger producers do not exist yet |
| Pending | Record and review each ability animation sequence on Android, including audible sound verification |
| Blocked | Publish REVIEW folder to GitHub; no remote or gh CLI configured in checkout |


## Aşama 04 — kısmi
- [x] Resmi hero referansını projeye al; 8 yön locomotion ve silah stil kliplerini runtime'a bağla.
- [x] FeetAnchor, gölge hizası, event-time attack clip ve otomatik test ekle.
- [x] Android production APK build/install/start ve emulator ekranını doğrula.
- [ ] Android'de gerçek combat test (QA sahnesi beyaz ekran verdi).
- [ ] 8 yön saldırı/hit/death ve yetenek başına authored body animation.
- [ ] Tüm kuşanılabilir ekipman katmanlarını animasyonlara entegre et.
