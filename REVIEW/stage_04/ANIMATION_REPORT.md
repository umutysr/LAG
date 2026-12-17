# Aşama 04 — Kahraman görseli ve animasyon raporu

## Uygulanan üretim
- Kullanıcının kırmızı kapüşonlu/pelerinli, turkuaz gözlü görseli `hero_reference.png` olarak saklandı ve yeni kahramanın palet, siluet, giysi ve oran referansı oldu.
- Image generation ile poz sayfaları üretildi; yerel Pillow hattı arka planı ayırdı, kareleri ortak 96×96 kanvasa yerleştirdi, 68 px görünür gövde yüksekliğini ve (48,92) ayak pivotunu eşitledi. Özgün poz kaynakları `art_source/hero/generated/` altındadır.
- Runtime `AnimatedSprite2D/SpriteFrames` yeni `hero_v3` PNG'lerini kullanıyor. Kök/navigation/çarpışma ayak pivotunda; gölge kökte sabit. Debug build'de F3 işaretleyicisi bulunur.

## Kare kapsamı
- Idle, walk ve run: sekiz yönün her biri 12 kare; 5 ana yön özgün çizildi, simetrik ara yönler yatay yansıtma ile üretildi.
- Unarmed combo 1–3, sword, heavy melee, dagger, bow, staff, hit ve death: her klipte 12 özgün kare. Silahsız combo ve silah stillerinin poz/akışları ayrıdır. Silah saldırı çizimleri doğu/batı yönlerinde mevcut; diğer yönlere özel poz çizimleri henüz yok. Hit/death çizimleri güneye özgü.
- Her sprite frame'i ayrı dosyadır; tekrar frame çoğaltma yok. GIF'ler production frame PNG'lerinden üretildi ve 12/12 farklı görüntü hash'i doğrulandı.
- Temas/bırakış/toparlanma kareleri `hero_animation_profiles.json` üzerinden combat controller'a bağlandı. Ok/asa mermi sistemi mevcut bırakış olayında çalışır.

## İnceleme materyalleri
`hero_before_after.png`, `hero_in_dungeon.png`, `hero_eight_directions.png`, `feet_anchor_debug.png` ve klip GIF'leri gerçek oyun kaynaklarıyla oluşturuldu. `android_gameplay.mp4` emulator screenrecord; 14.77 saniye, Android codec çözünürlük hatası sonrası 720×1280 fallback. `feet_anchor_debug.png` ekran görüntüsü üzerine konum açıklaması olarak işaretlenmiştir; canlı F3 debug ekran kaydı değildir.

## Bilinen eksikler
- Saldırı klipleri 8 yöne özgün çizilmedi; hit/death tek yönlüdür.
- Yeteneklerin 40×5 gövde görselleri eski v2 poz kaynaklarını kullanmaya devam ediyor; bu görevde yeni her yeteneğe özel gövde klibi üretilmedi.
- Equipment attachment anchor altyapısı var; farklı kuşanılmış item'ların tüm animasyon yönlerine çizilmiş sprite layer entegrasyonu tamam değil.
- Android QA-only silah test sahnesi boş beyaz ekran verdi. Bu yüzden Android'de savaş animasyonlarının ve yay/asa saldırılarının cihaz üstü kontrolü başarısız/engelli kaldı; bu sahne normal oyuna eklenmedi. Üretim APK'sı Android emülatöründe açıldı ve gerçek oyun görüntüsü alındı. Fiziksel cihaz testi yapılmadı.
