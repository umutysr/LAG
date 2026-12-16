# Görsel kalite raporu

## 2026-12-16
- Godot macOS menüsü ve Android API 37 emülatörü ekran görüntüleri gerçek uygulamadan alınıp incelendi.
- Dikey ekranda siyah letterbox görüldü; `expand` görünüm alanı ve dinamik oda/HUD konumlarıyla düzeltildi. Yeniden alınan menü ekranında görünür kenar boşluğu kalmadı.
- İlk oyun görüntüsünde aktörlerin üst üste çizilmesi saptandı; Y sıralaması ve düşmanlar arası uzaklık kuvveti eklendi.
- Kahraman ve düşman görselleri hâlâ tek kare konsept kırpımlarıdır; profesyonel yönlü animasyon, pelerin/uzuv kareleri ve atak animasyonları yok. Oyun içi sprite okunabilirliği ve gerçek 20:9/yakın 9:16 cihazlarda HUD ölçeği sonraki görsel kontrolde tekrar gözden geçirilmeli.
- Saldırı efekti mevcutta alan yayı; animasyon temasına daha sıkı bağlanan kare bazlı trail/impact iyileştirmesi gerekli.

- 7,4 saniyelik gerçek Android emülatör oynanış videosu `previews/gameplay/first_playable.mp4` olarak kaydedildi; 3. saniye karesi görüntülenip denetlendi. Emülatör kayıt çözünürlüğü yan sütunlar ürettiğinden video, oyun görüntüsünü kırparak dışa aktarıldı.
