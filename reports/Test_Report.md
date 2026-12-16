# Test raporu — ekipman ve rastgele başlangıç temeli

## Otomasyon
- `./test.sh`: PASS — var olan oynanış smoke testi (run, 5 düşman, hit frame, combo buffer, frost resource, hasar, pause/resume).
- `godot --headless --path game --script res://tests/progression_test.gd`: PASS — 40 aktif, 80 pasif, 200 eşya; 3.200 kombinasyon; A02 yay kilidi; M02 bağımsız koşul; deterministik seed.
- 100.000 seed süpürmesi tüm 3.200 çifti gördü.
- 100.000 ayrı ekipman düşüş zarı/kaynak ve 100.000 rarity zarı ölçüldü (`LOOT_DISTRIBUTION.csv`).

## Android
- `build_android.sh` debug export PASS.
- API 37 Pixel_10_Pro_XL emülatörüne kurulum/açılış PASS; gameplay HUD ve inventory ekranı görüntülendi.
- Logcat'te Godot/GL başlatması ve ilk shader cache recompilation uyarısı görüldü; fatal crash görünmedi.
- Fiziksel cihaz ve performans/FPS testi yapılmadı.

## Sınırlar
Bu testler 30 kat, boss döngüsü, bütün 120 ability efekti, pasif runtime statları, tam loot/drop pickup-ekonomi simülasyonu, save migration ve ekipman görsel katmanlarını kapsamaz.
