# Test raporu

- Godot 4.7.2 headless editor/import/parse: başarılı; GDScript parse hatası yok.
- `game/tests/smoke_test.gd`: başarılı — koşu açma, beş ayrı düşman türü, saldırı temas karesi hasarı, ikinci saldırı tamponu/kombo, buz becerisi mana tüketimi, oyuncu hasarı, duraklatma/devam.
- Android APK: Pixel_10_Pro_XL API 37 emülatörüne kuruldu ve başlatıldı. Menü ve oyun içi ekran görüntüsü ile 7,4 saniyelik oynanış videosu alındı; video karesi gözle incelendi. `FATAL EXCEPTION`, GDScript parse hatası veya Godot ERROR kaydı görülmedi; ilk shader cache derlemesi uyarısı dışında.
- Gerçek fiziksel Android cihaz testi yapılmadı. Sürekli FPS, arka plana alıp devam, ses, uzun oyun ve otomatik UI etkileşim ölçümleri yapılmadı.
