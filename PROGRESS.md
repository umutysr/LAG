# İlerleme

## 2026-12-19 — Stage 04.7 ilk menü teslimi (kısmi, performans engeli açık)
- Başlangıç: `7cbb120efb60fb0453b0509b3f42efd1d71edabf`. Yeni Android başlık sahnesi, L.A.G. ikon katmanları, Türkçe serif fontlar, menü/ayar/arşiv/yeni karakter arayüzleri, ölüm varyantı ve özgün menü müziği eklendi.
- `LAG_04_7_CinematicMenu.apk` tekrar dışa aktarıldı, debug v2/v3 imzası doğrulandı. Başlık, ayarlar, arşiv ve isim oluşturma ekranları Android 16 emülatöründe görüntülendi. Mevcut Pixel_10_Pro emülatöründeki canlı kayıt SHA-256'sı değişmedi.
- Menüdeki tam ekran shader'lar hafif sis dokularına çevrildi ve sis katmanının yanlış z-order referansı düzeltildi. Buna rağmen AVD `screenrecord` kare hızı 04.7 hedefi için yetersiz ölçüldü. 10 dakikalık performans, farklı oranlar, yeni oyun/Continue/ölüm uçtan uca akışları tamamlanmadı.
- `REVIEW/stage_04_7/` raporları ve gerçek Android kayıtları kısıtları açıklar. Dikey referans 1 ekli değildi; dünya sahnesinin 16 bağımsız animasyon katmanı henüz üretilmedi. 04.8'e geçilmedi.

## 2026-12-16 — İlk dikey oda ve Android açılış kilometre taşı
- Makine: macOS 27.3, arm64 Apple M2 Max GPU, 32 GiB RAM, 585 GiB boş disk. Metal 4 var; Xcode Metal Toolchain CLI bileşeni yok.
- Godot 4.7.2 stable; eşleşen Android export şablonları mevcut. OpenJDK 17.0.21 ve Android SDK/NDK/Build Tools mevcut. Godot 4.7 Android dışa aktarma gereksinimleriyle eşleşen platform 35, build-tools 35.0.1, NDK 28.1.13356709, CMake 3.10.2.4988404 yüklü.
- Özgün Gezgin, beş düşman ve Forgotten Dungeon konseptleri üretildi; ikon eklendi.
- İlk dikey oda: 5 farklı düşman görseli/takip/telegraph, hareket, üç aşamalı temel saldırı ve tampon, kaçınma, gölge/buz/alev becerisi, can/mana, menü/duraklat/ölüm akışı, dinamik uzun ekran düzeni.
- Godot headless import ve GDScript parse geçti. Smoke test geçti. 31 MB debug APK üretildi; API 37 Pixel_10_Pro_XL emülatöründe kuruldu/açıldı; oyun ekran görüntüsü ve 7,4 saniyelik gerçek oynanış videosu incelendi.
- Henüz tamamlanmayanlar: kare bazlı karakter animasyonları, boss, tam ekonomi/loot, kayıt, biyomlar, gerçek cihaz testi, performans ölçümü, ses ve release imzası.

## 2026-12-16 — Ekipman ve rastgele başlangıç temeli
- `pre-equipment-revision` Git etiketi, önceki temiz commit'i koruyor. Onaylı dungeon artwork değiştirilmedi.
- Seed'den deterministik ve filtresiz aktif/pasif seçim; 2 aktif, 5 pasif yuvası; başlangıç equipment boş. 100.000 seed kontrolünde 3.200/3.200 çift gözlendi.
- 40 aktif, 80 pasif ve 200 ekipman tanım kataloğu; equipment condition service; envanterde unique item instance temeli; atomik save ve yedek dosya yaklaşımı.
- Envanter prototipi HUD'a eklendi. 3 kılıç ve 9 arketip örnek ekipman ikonu üretildi ve temas sayfaları görsel olarak incelendi.
- Otomatik doğrulama: 100.000 rarity zarı (ölçülen dağılım `reports/LOOT_DISTRIBUTION.csv`), 100.000 seed ile 3.200 çift, eşya ve yetenek gereksinimi testleri.
- Eksik: her eşyanın özgün artwork/lore/localization'i, boss/sandık kaynaklarının dünya pickup akışına bağlanması, gerçek item skill effect/animation, tamamlanmış 80 passive runtime statları, inventory compare/merchant/sort, çok kat/boss akışı, Android yenileme APK testi. 200 tanım sayısı final içerik tamamlandı demek değildir.

## 2026-12-16 — Final revision görsel/harita doğrulama kilometre taşı (kısmi)
- Başlangıç ölçümü `previews/final_revision/before/` altına alındı. Kaynakta aktif scene tek statik Sprite2D ve tam ekran backdrop kullanıyordu; gerçek animation frame kaynakları ve floor graph yoktu. Bu nedenle eski animasyon revizyonları runtime görünümünü değiştirmiyordu.
- Üç kahraman adayı üretildi ve mobil ölçekte karşılaştırıldı. Aday 2 sahneye bağlandı; yürüyüş ve üç farklı silahsız combo sprite kareleri `AnimatedSprite2D/SpriteFrames` ile çalışıyor. Henüz 12 kare, tam 8 yön veya warrior/archer/assassin/mage animasyon kapsamı değildir.
- İlk kat 100×100 tile, 14 oda ve loop corridor ile üretiliyor; kamera takibi ve dokunarak A* yolu çalışıyor. 1000 seed testi oda sayısı, bağlantı, 2+ loop, tuzak spawn mesafesi ve yürüme rotalarını doğruladı. Tek dungeon biyomu ve basit oda şablonları var; 30 kat progression yok.
- Yeni modüler tile atlası, trap rune pulse, torch flicker, şeffaf hareketli fog ve 30 saniyelik sentezlenmiş dungeon ambiyansı eklendi. Onaylı `forgotten_dungeon_bg.png` değiştirilmedi. Bitkiler, fog-of-war/duvar görüşü, diğer biyom hareketleri ve çeşitli ortam SFX henüz yok.
- Inventory koyu obsidian/gold çerçeve, portre, 5 ekipman slotu, stat özeti ve 5 kolonlu grid ile güncellendi ve emülatör görüntüsünde incelendi. Eşya compare/satış/sıralama ve animasyonlu ekipmanlı hero preview eksik.
- `./test.sh`: smoke test ve 1000 seed dungeon testi geçti; smoke test sürecinde ambience WAV/playback için ObjectDB/resource exit uyarısı sürüyor. 128×128 dünya denemesi Android'de başlangıç ekranında uzun kaldığı için geri alındı; son tasarım 100×100 haritada 17–20 tile odalar kullanıyor.
- 100×100/17–20 build Android debug APK olarak dışa aktarıldı, emülatöre kuruldu ve yeni run açıldı. Gerçek emülatör 10,65 saniyelik video kaydı alındı; logcat'te fatal/ANR/script error filtresi boştu. APK imzası v2/v3 doğrulandı.
- Bu checkpoint tam sürüm değildir. 30 kat, 6 boss/biome, oynanabilir 120 yetenek, 200 özgün eşya sanatı, ending ve cihaz kalite/test kapsamı eksiktir.

## 2026-12-16 — Animation Bible runtime pass (partial)
- Read and added the complete owner-provided `ANIMATION_BIBLE.md` to the project root.
- Preserved all 40/80 stable ability IDs; mapped Bible archer R01–R10 to existing A01–A10 and passive RP01–RP20 to AP01–AP20. Generated exact 120 profiles with timing, movement/trigger text, cue text and 600 cumulative level motifs.
- Generated 40 distinct active key poses and 200 cumulative per-level pose variants; inspected the 40×5 contact sheet. Added distinct offline 22.05 kHz cue WAVs for all 120 IDs.
- Integrated per-ability active SpriteFrames, selected level pose, actual animation-event hit resolution, equipment re-check and cue playback. W03 level-3 pose, damage event and audio playback passed the Godot smoke test.
- Android Debug APK rebuilt, v2/v3 signature verified, installed with `adb install -r` on emulator, and main menu/first-floor screenshots inspected (`previews/animation_bible/android/`). No runtime crash was seen. Audio was not audibly verified because the emulator backend is silent; initial SwiftShader cold startup took roughly 25–30 seconds.
- `./test.sh` passed: asset validation (120 IDs/600 profiles/200 distinct active level poses/120 unique WAVs), Godot import, combat/ability smoke test and 1000-seed dungeon test. Godot shutdown still warns about retained ObjectDB/audio references.
- Incomplete: 80 passive runtime triggers and 400 passive visual stages, all 40 distinct gameplay actions/impact visuals, and per-ability runtime playback review. Do not call this full Bible implementation.
- Prepared local `REVIEW/ABILITY_ANIMATION_MATRIX.md` plus two contact sheets. GitHub not updated because checkout has no git remote and `gh` CLI is unavailable.

## 2026-12-17 — Animation phase coverage and Android direction fix (partial)
- Runtime capture from the rebuilt APK confirmed the first floor is open and the new hero/active clips are visible. The east/southeast walk mapping previously raised missing `walk_se`; locomotion now mirrors the supported west/southwest clips and the rebuilt APK was installed on emulator `emulator-5554`.
- Expanded `animation_coverage_test.gd`: every one of 40 active IDs at levels 1–5 now traverses anticipation, windup, unique level contact, follow-through and recovery in the actual scene timer. It verifies event timing, mana/cooldown, level texture and ability WAV: 1000 phase checks. Every one of 80 passive IDs traverses its dispatcher and all five cumulative motifs with its own WAV: 400 stage checks.
- This test exposed two runtime timing defects: the windup frame was unreachable due to overlapping frame conditions, and short attacks could end before recovery. Phase boundaries now use a non-overlapping windup/contact window and the remaining authored recovery duration.
- The Android first-floor screenshot was visually inspected at `previews/animation_bible/android/final_build_first_floor.png`. Android audio was not acoustically verified (emulator launched without audio).
- Still incomplete: shared active prep/follow/recovery body poses; distinct hit geometry/trajectory/environment response for 40 active skills; actual gameplay producers for multiple passive trigger types; complete per-skill Android capture/review. Thus, despite 1000 passing phase checks, the Animation Bible is not fully implemented.


## 2026-12-17 — Görev 04 karakter/animasyon üretimi (kısmi)
- Resmi kullanıcı karakter referansı `art_source/hero/reference/hero_master.png` olarak arşivlendi. Yeni poz üretimi image generation + Pillow sprite processing hattıyla yapıldı; gerçek runtime hero texture/frames `hero_v3` oldu.
- 12 karelik 8 yön idle/walk/run; 12 ayrı kareli unarmed combo 1–3 ve sword/heavy/dagger/bow/staff/hit/death klipleri eklendi. Saldırı frame olayları weapon profile/combat controller zamanlamasına bağlandı. Ayak pivotu (48,92), 96×96 kanvas ve sabit kök gölgesi kullanılıyor.
- `./test.sh` geçti: hero visual testi dahil, 1000 seed dungeon, persistent population ve combat regressions. Bazı Godot headless testleri çıkışta ObjectDB/RID/audio leak uyarısı veriyor.
- Debug APK yeniden üretildi; v2/v3 imza doğrulandı; `emulator-5554` üzerine kuruldu ve production oyunu açıldı. FATAL/ANR/script/parse error taraması boş. Gerçek Android emulator gameplay capture 14.77 sn; cihaz fiziksel değil.
- Android QA combat scene beyaz ekranla sonuçlandığı için unarmed/yay/asa saldırıları Android'de doğrulanamadı. Bu nedenle görev tamamlandı sayılmaz. Tam sekiz yön saldırı/hit/death, skill başına authored body animation ve equipment sprite layer kapsamı da açık.

## 2026-12-18 — Stage 04.6.2 grid movement (kısmi)
- Gerçek çapraz AStarGrid2D komşuluğu, Chebyshev heuristic ve köşe kesmeyi engelleyen çapraz modu eklendi. Her waypoint tek eylem/tur; tüm rota ve varışlar karo merkezinde.
- Oyuncu/düşman spawn/restore, stairs, loot ve escape konumları ortak cell/center dönüşümünü kullanıyor. Aynı karo komutu no-op; kapalı karo tıklaması reddedilir.
- 100 karo × 9 nokta motor testi 900/900 (0 px sapma); açık 5×5 diyagonal rota 5 adım; sekiz yön testi ve köşe engeli geçti.
- `./test.sh` tam geçti; APK yeniden üretildi/Pixel_10_Pro AVD'ye yüklendi ve oyun sahnesi açıldı. Emulator screen recordings, atlas scale review ve test raporu `REVIEW/stage_04_6_2/` altında.
- Sınırlı doğrulama: 900 fiziksel ADB dokunuşu, her yönde savaş/kaçış, köşe engeli oyun içi dokunuşu ve Android runtime idle/walk/run overlay testi yapılmadı. `CHARACTER_SCALE_AUDIT.md` atlas/sahne transform denetimidir; canlı kamera ölçek ölçümü değildir. Dodge için ayrı hero_v3 atlası yok.

## 2026-12-19 — Stage 04.6.3 Android hareket ve karakter görsel denetimi
- Başlangıç commit'i `be789370c9ac169a24b31020d025c13cf89c7689`; sekiz yön ve karo merkezli hareket korundu. Yakın/menzilli saldırı uzaklığı piksel düzleminde Chebyshev olarak sınırlandı; duvar görüş hattı denetimi yerinde.
- Android'de 100 karo × 9 gerçek ADB dokunuşu 900/900 geçti; ölçülen merkez hatası 0 px. Aynı karo içindeki tekrarlar ilave tur harcamadı. Sekiz yön gerçek dokunma hareketi 8/8; saldırı 8/8; dash/kaçış 8/8 geçti.
- Emülatörde düz 20 karo ve çapraz 20 karo rotaları A* tarafından 20'şer adım ve turda tamamlandı. Tek geçitli engel rotası 18 adımda, düşmana yaklaşma 2 adımda ve uzaklaşma 18 adımda tamamlandı; bütün varışlar karonun merkezinde kaldı.
- Çapraz yay ve asa saldırısı Android'de geçti; 128 px Chebyshev mesafesinde 320 px yay ve 224 px asa menzili doğrulandı. Duvar köşesinde görüş hattı/atak reddi geçti. Desktop combat regression ayrıca çapraz maksimum menzil sınırlarını denetledi.
- Idle/walk/run ve sekiz yönlü animasyonlar canlı Android sahnesinde incelendi. Hero V3 tasarımı/atlası korunarak sabit 96×96 hücre, sprite ölçeği 1.10 ve FeetAnchor (48,92) kullanımı doğrulandı. Kılavuz çizgileri yalnızca kaydedilmiş test PNG'sinde; APK'da yok. Ayrı dodge atlası ertelendi.
- `REVIEW/stage_04_6_3/` içine test CSV'leri, Android `screenrecord` kaynaklı dört H.264 video ve raporlar eklendi. `./test.sh` geçti; mevcut headless ObjectDB/resource cleanup uyarıları geçiş mesajlarından sonra çıktı.
- `game/builds/android/LAG_04_6_3_FinalMovement.apk` üretildi; APK v2/v3 imzası doğrulandı, emülatöre kuruldu, menüden gerçek oyuna ADB dokunuşuyla geçildi. Fatal/ANR/script hatası yok. 04.7 aşamasına geçilmedi.


## 2026-12-20 — Stage 05 ilk uygulama paketi (kısmi; tamamlanmadı)
- `LAG_05.zip` açıldı; içindeki `LUNA_05.md` tam okundu ve altı referans PNG ayrı ayrı incelenip `art_source/references/stage_05/LAG_05/` altında saklandı.
- Altı referansa dayalı altı ayrı üretilmiş atlas kaynak masterı ve 96 tematik tile/duvar/dekor PNG’si eklendi. Oyun haritası ilk beş katta kata özel zemin, duvar varyantları ve seed tabanlı duvar dekorları kullanıyor; kaynak/yeniden üretim manifesti ve Pillow gereksinimi mevcut.
- HUD beş ayrı dokunmatik eyleme taşındı: iksir, iki mevcut/atanmış aktif yetenek, silaha göre ikon değiştiren tek saldırı ve tur harcamayan envanter. Yeni koşular için iki farklı rastgele aktif yetenek, eski kayıtlara yeniden atama yapmayan migration, iksir sayacı/tüketimi, uzun basılı açıklama ve görünür menzilli hedef seçimi eklendi. Çapraz köşe görüş kontrolü grid adımlarıyla aynı no-corner-cut kuralını izliyor.
- Beşinci katta Bell Warden boss kaydı/varlığı ve tur tabanlı bir turluk telegraph (hammer/chain/half-health resonance), yenilgiyle kilit açma eklendi. 200 seed × 5 kat için yeni içerik kontrat testi yazıldı.
- `./test.sh` geçti; Godot kapanışında mevcut ObjectDB/resource cleanup uyarıları kaldı. `STAGE05_CONTENT_CONTRACT_PASS` 200 seed × 5 tema (1.000 kat örneği) doğruladı. İzole QA Android APK kuruldu; M2 Max host OpenGL ES renderer teyit edildi ve beş katın gerçek ekran görüntüsü alındı. Referans/gerçek Android karşılaştırmasında görünür sanat yoğunluğu yetersiz bulundu. Android tam etkileşim/perf/boss matrisi ve üretim APK doğrulaması henüz açık. Bu aşama tamamlanmış değildir: referanstaki oda-özel oynanış (anahtar/kapı, su akıntısı, arşiv nişi, kafes/pulley, mühürlü eşik), ayrı boss arena geçişi, canlı Android dokunmatik/equip/boss test matrisi, istenen gerçek ekran kayıtları ve uzun performans ölçümü henüz tamamlanmadı. 06’ya geçilmedi.

## LAG_052 / Stage 05.2 devam noktası (2026-12-23)

- `/Users/umutyasar/Downloads/LAG_052.zip` dışarıda `/tmp/LAG_052/LAG_052` altına açıldı. `LUNA.md` tamamen okundu. Bağımsız `check.gd` geçti; `verify.gd -- 1 1000` ve `export.gd` çalıştırıldı. Bağımsız örneklerdeki 10 `start*.png` ve 10 `map*.png` contact sheet ile görsel olarak incelendi. Yerel Godot 4.7.2 kullanıldı (arşiv raporu 4.8 derlemesini söylüyor).
- `vault/` kaynakları `game/scripts/vault/` altına alındı; theme0 atlası oyun kaynaklarına eklendi. Yeni koşular `vault_version=2` alıyor; kat üretimi mevcut floor seed'i Plan/Bridge yoluna aktarıyor; işaretsiz eski kayıtlar legacy yolda kalıyor. Kapıların yol aramasına dahil edilmesi, tur başına kapı etkileşimi, kayıtlı keşif/anahtar, görünür düşman, atlas zeminleri ve boss arena boyut garantisi eklendi.
- `vault_generation_test.gd` 1500 floor kontrolünü geçti. Proje testleri tek tek: smoke, tap navigation, stage 04.6.2 grid, animation coverage, hero visual, dungeon generation (1000 seed), vault generation, persistent population, combat system ve turn system geçti.
- Tam `./test.sh` ikinci çalıştırması kullanıcı durdurduğunda aktifti. Süreç `STAGE_04_6_2_GRID_PASS` sonrasında iptal edildi; tam paketin tamamı ikinci kez doğrulanmadı. İlk tam çalıştırmada `turn_system_test.gd` testi kamera/visibility setup nedeniyle hata vermişti; test setup düzeltildi ve bu test tekil çalıştırmada geçti.
- Android emülatör (Android 17, 720x1600) üzerinde önceki debug APK build edildi ve kuruldu; yeni koşu ekranı alındı. Kaydın `vault_version=2`, katın `vault.version=2`, 14 odalı olduğu görüldü. Daha sonraki kod değişikliklerinden (kapı rotası ve boss arena düzeltmesi) sonra APK henüz yenilenmedi.
- Emülatörün eski kayıt JSON'ları `REVIEW/stage_05_2/android_saved_run_before.json` ve `android_saved_run_backup_before.json` içine alındı; yeni koşu snapshot'ı da `android_new_run.json`. Bunlar kişisel test verisi olabileceğinden commit öncesi sil veya yalnızca yedek olarak /tmp'e taşı; test bitince eski kaydı emülatöre geri yükle.
- Devam edildiğinde: tam `./test.sh` bitir; yeni APK'yı build/kur ve Android’de kapı/anahtar/rotayı doğrula; eski kaydı continue ile kontrol edip emülatörde geri yükle; 10 seed Android başlangıç görüntüsü, 3 koşu videosu, 10 dk performans ölçümü ve imzalı APK/raporları mümkün olduğunca üret; kapsamı doğrulukla raporla. `06` aşamasına geçme, yalnız ilgili değişiklikleri commit edip `main`e gönder.
- Başlangıçta zaten dirty olan `REVIEW/stage_04_6_2/TILE_CENTER_TESTS.csv`, `.idea/`, `REVIEW/stage_04_6_2/*`, `REVIEW/stage_04_7_1/final_android_check.png`, `REVIEW/stage_05/*` ve `art_source/processed/*` dosyalarına dokunulmadı; commit kapsamına alma.

## LAG_Run paketi entegrasyonu (2026-12-23)

- `/Users/umutyasar/Downloads/LAG_Run.zip` `/tmp/LAG_Run/LAG_Run` altına açıldı ve `INTEGRATION.md` tamamen okundu. Bağımsız Godot testleri ve 10 örnek harita incelendi. Kaynak kodu koruyarak `vault/` algoritması oyunun yeni koşu üretimine bağlandı; sabit oda üretimi yeni koşularda kullanılmıyor, eski v2 kayıtları uyumluluk yolunda açılıyor.
- 35 kat, 6 boss kimliği/telegraph, hikâye arşivi/final, 40 aktif ve 80 pasif yetenek, 200 ekipman kimliği, benzersiz eşya ikonları ve 80 silah dünya sprite’ı entegre edildi. Paylaşılan düşman hareketleri kimliğe özgü hazırlık, temas, toparlanma, hareket ve ölüm efektlerine ayrıldı. Onaylı ana menü/karakter/müzik/kayıt verisi korundu.
- Tam `./test.sh` Godot 4.7.2 altında geçti: 1.000+ seeded generation kontrolleri, 1.750 vault katı, 35 kat ilerleme/kayıt, yetenek, altı boss, ödül ve çıkış kilitleri. Godot bazı headless test kapanışlarında ObjectDB/resource cleanup uyarısı yazdı; test süreçleri başarı koduyla bitti.
- Android 17 `Pixel_10_Pro` AVD’de son APK kuruldu/çalıştırıldı; ana menü, eski kaydı sürdürme, kat 1 ve ANILAR ekranı gerçek ekran görüntüleriyle incelendi. Oynanış videosu 720×1600, ~60 fps olarak ölçüldü. APK v2/v3 imzası doğrulandı (sertifika SHA-256: `746d89003ef81b87726855a6743b228d44dfb01ff73dfcf693a066ccc982a969`).
- Android beceri ağacındaki harf harf dikey akan metin bulundu ve ScrollContainer/HBox genişliklerini genişletip devre dışı yatay kaydırmayla düzeltildi. Yenilenen APK’da beceri listesi yatay olarak okunaklı ve düğmeler satır sonunda kaldı.
- Final APK, kayıtlı eski koşu açıkken 0–600 saniye arası 11 örnekle ölçüldü. PSS 60. saniyede 198.0 MB, 120–600 saniye arasında 195.56–195.59 MB; PID ve AVD bağlantısı korundu. İlk 0 saniye örneği 112.3 MB (startup). CSV `REVIEW/stage_05_2/lagrun_android_stability.csv` altında. Android’de 35 katı sıralı boss bitiriş koşusu yapılmadı; kat/boss kapsaması headless testlerle doğrulandı.
- 06. aşaması başlatılmadı. Android’in orijinal kullanıcı kaydı `/tmp/lagrun_android_preserve/app-data-before.tar` yedeğinden geri yüklendi; geri yüklenen kayıt `vault_version=2`, kat 1, şema 3 olarak doğrulandı. Kişisel save snapshot’ları commit edilmedi.

## 2026-12-24 — Kapı etkileşimi düzeltmesi (e3d25fe)
- Kapalı kapı hedefi navigasyon reddinden önce çözülerek erişilebilir ön kareye yönlendiriliyor. Karakter kapının önüne geldikten sonra normal kapı otomatik açılıyor; kilitli kapı anahtarsız mesaj veriyor, anahtarla açılıyor. Kapı açma bir tur; açılma durumu vault kaydında tutuluyor.
- Otomatik rota ve dokunma kapı etkileşimi ortak durum kurallarını kullanıyor. Gerçek duvarlar kapalı kaldı; gizli kapının `hidden → locked` keşif geçişi korundu ve keşif kaydediliyor.
- `tap_navigation_test.gd` gerçek dokunma olayı girişleriyle normal/anahtarlı/anahtarsız/gizli kapı, kilit üzerinden otomatik rota, açılan kapıdan geçiş ve duvar reddini denetliyor. `vault_generation_test.gd` kapı etkileşimi ve kayıt geri yüklemesini ek olarak kapsıyor.
- İlgili Godot testleri geçti. Debug APK `builds/android/LAG_Debug.apk` üretildi ve Android emülatörüne kuruldu. İlk emülatör turunda kapı senaryoları Godot dokunma testinde doğrulanmış, fiziksel kapı dokunuşu ayrıca yapılmamıştı.
- 06. aşaması başlatılmadı.

## 2026-12-24 — Uzaktan kapı dokunuşu (2a5970b düzeltmesi)
- `_request_tapped_door()` artık rota kurulduktan sonra `_continue_auto_walk()` çağrısını koşulsuz yapıyor; uzaktaki kapı dokunuşu ilk yürüyüş eylemini başlatıyor. Başka hedef seçilince kapı niyeti temizleniyor; düşman tehdidi rotayı keserse bekleyen etkileşim temizleniyor.
- Dokunma testi uzaktan kapıya 1, 3, 5 ve 10 adım; çapraz yaklaşım; uzaktan kilitli kapı/anahtar yok; anahtarla açma; rota iptali; kapı yakınında düşman senaryolarını kapsıyor. Başlangıç hücresi ile gerçek varış ve tur sayısı denetleniyor; kapı önüne ışınlama yok.
- Android emülatöründe gerçek ADB dokunuşuyla yaklaşık 3 karo uzaktaki kapıya yürüyüş ve açılma doğrulandı. Kayıt dosyasında `18,38` kapısı `open`, oyuncu son konumu komşu karoda. Kapıya yakın düşman görünür durumdaydı. Görsel kanıt `REVIEW/door_remote_emulator.png`.
- 06. aşaması başlatılmadı.

## 2026-12-24 — Görüş, sis ve kilitli kapı görselleri
- Vault görüşü 7 karo yarıçapında, duvar/kapalı kapı görüş engeli ve köşe sızıntısı kontrolüyle güncelleniyor. Görünürlük maskesi yalnız gözlem veya kapı geçişinde yenileniyor; 0,28 saniyelik yumuşak geçişte mask texture'ı seyrek aralıklarla güncelleniyor. Keşfedilmiş alanlar save/load içinde korunuyor; hatırlanan zeminler karartılıp düşük doygunlukla çiziliyor.
- Altı biyom için birbirinden ayrı, düşük opaklıklı atmosferik sis renkleri eklendi. Kilitli kapılara koyu konturlu özgün pixel art asma kilit; görünür değilken soluk görünüm, anahtar varken sıcak nabız ve açılırken küçülüp kaybolma eklendi. Anahtar zemini, temas gölgesi/altın kenar ışığı ve HUD anahtar durumu güncellendi.
- `vault_visibility_test.gd`, `tap_navigation_test.gd` ve `vault_generation_test.gd` geçti. Test kapsamı altı biyom maskesi, 7 karo görüşü, duvar/kapalı-açık kapı, köşe, keşif kaydı, 1/3/5/10 karo dokunma rotası, çapraz yaklaşım, anahtar yok/var, rota iptali ve yakındaki düşmanı içeriyor.
- Gerçek Android ekran görüntüleri ve 11,92 sn oyun videosu `REVIEW/fog_biomes/` altında. Emülatörde anahtarsız kilit mesajı, anahtarla açma/HUD, gizli kapıyı dokunarak keşfetme ve anahtar toplama gerçek ADB dokunuşlarıyla görüldü. Altı biyomun ayrı Android kat görüntüleri alındı. Kaydedilmiş keşif/açık kapı yüklemesi headless persistence testinde geçti.
- Performans ölçümü `android_performance.csv` içinde: SwiftShader emülatöründe video yakalarken ortalama 14,26 fps ve `gfxinfo` örneğinde 8/10 janky frame (medyan 69 ms, p90 150 ms); bu değerler fiziksel Android GPU performansını temsil etmiyor. APK yeniden dışa aktarıldı: `builds/android/LAG_Debug.apk`.
- Son yeniden kurulumdan sonra emulator ekran yakalaması düz renkli boş surface döndürdü; bu son APK ile tüm altı biyom/kapı/anahtar etkileşim matrisi yeniden teyit edilemedi. Önceki çalışan emulator APK’sindeki dokunma kanıtları ve headless testler geçerli; bu sınırlama Android tam matrisinin tamamlandığı anlamına gelmez. 06. aşaması başlatılmadı.
