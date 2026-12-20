# Stage 05 — ara durum raporu (tamamlanmadı)

## Görsel referansları ve uygulanan değişiklikler

- `art_source/references/stage_05/LAG_05/` içindeki altı kullanıcı referansı ayrı ayrı okundu; referans PNG’leri ve tam `LUNA_05.md` burada tutuluyor.
- `art_source/produced/stage_05/asset_manifest.json` her üretilmiş masterı uygun referansla eşliyor. Altı masterdan 8 zemin, 4 duvar ve 4 dekor parçası/tema çıkarılıyor. Üretim komutu: `python3 -m venv .venv-art && .venv-art/bin/pip install -r tools/art/requirements-stage05.txt && .venv-art/bin/python tools/art/build_stage05_assets.py`.
- İlk beş kat kata özel zemin/duvar varyantları ve seed tabanlı duvar dekorları kullanıyor. Harita hâlâ mevcut 14 odalı bağlantılı üreticiyi kullanıyor; katta oda ve 1–3 tile koridor var.
- HUD: iksir, iki aktif beceri, silah/fist ikonlu saldırı ve ücretsiz envanter. Yeni koşu iki farklı aktif beceri alıyor. Mevcut koşu migration’ı eski yuvaları yeniden çekmiyor. Menzilli elle saldırı düşmana yürümüyor; hedef yalnız mevcut görüş hattında ve menzil içindeyse seçiliyor. Köşe görüş hattı no-corner-cut grid kontrolüne bağlandı.
- 5. kat boss kaydı, ayrı boss sprite kaynağı ve sıra tabanlı bir tur önceden işaretlenen hammer/chain/yarı can rezonans saldırıları eklendi; ölüm state’i çıkış kilidini kaldırıyor.

## Otomatik test

- `./test.sh`: geçti. Animasyon kataloğu, smoke/UI, sekiz yön ve 900 merkezleme, 1000 seed dungeon, persistent population/save, combat, sıra sistemi, kamera ölçeği regresyonları geçti. Kapanışta mevcut Godot ObjectDB/resource cleanup uyarıları sürüyor.
- `STAGE05_CONTENT_CONTRACT_PASS`: 200 seed × 5 kat (1.000 kat örneği), 14 oda, çıkış erişilebilirliği, her katta başlangıçta bir iksir loot kaydı, 5. kat boss kilidi ve farklı iki aktif seçim doğrulandı.

## Android emülatör

- İzole `com.umutyasar.lag.stage05qa` paketi üretildi ve `emulator-5556` cihazına kuruldu. Godot logu `OpenGL ES 3.0`, Google/Apple M2 Max Android Emulator OpenGL ES Translator renderer’ını bildirdi.
- Gerçek Android framebuffer ekran görüntüleri `android_floor_01.png` … `android_floor_05.png` olarak kaydedildi; her kata QA kontrol kanalıyla geçildi. `reference_vs_actual_floor01.png` referans 1 ile gerçek oyun ekranını yan yana gösteriyor. Gerçek görüntü karşılaştırmasında zemin/duvar ayrıntısı ve sahne yoğunluğu referansın gerisinde; bu nedenle sanat kabulü tamamlanmış sayılmıyor.
- Android’de her silah/menzil, touch-panel etkileşimi, bossu girişten çıkışa oynama, üç en-boy oranı/zoom, 10 dakikalık performans ve kat başı video matrisi henüz çalıştırılmadı. Bu kontrolleri geçmiş gibi raporlamıyorum.

## Açık kabul kriterleri

- Floor 01–05 için referanslardaki oda rollerine özgü kapı/anahtar, su kanalı/akıntı, arşiv nişi ve basınç taşı, asılı kafes geçişleri, beş mühür eşiği gibi oynanabilir mekanikler henüz tamam değil.
- Boss arena ayrı bir giriş/çıkış odası/sahnesi değil; saldırı animasyonları için telegraph çizimleri ve koreografi de final kalite seviyesine gelmedi.
- Duvar fade/FOV, animasyonlu su/sis/ateş/zincir ve tematik oda dekorları, boss ödül/ölüm akışı Android’de uçtan uca doğrulanmadı.
- İstenen her kat keşif videoları, boss dövüşü, kontrol paneli/equip videosu, ekran oranı görselleri, performans raporu ve 10 dakikalık ölçüm paketi eksik.

Bu nedenle Stage 05 bitmiş değil; bu dal yalnızca çalışır ara pakettir. Stage 06’ya geçilmedi.
