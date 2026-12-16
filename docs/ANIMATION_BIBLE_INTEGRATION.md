# ANIMATION_BIBLE entegrasyon durumu

Kaynak rehber proje kökündeki [`ANIMATION_BIBLE.md`](../ANIMATION_BIBLE.md) dosyasıdır. Üretim profilleri `game/resources/catalogs/ability_animation_profiles.json` dosyasına rehberden alınır. Proje içindeki okçu `A01–A10` kimlikleri rehber `R01–R10` kimliklerine; proje `AP01–AP20` kimlikleri rehber `RP01–RP20` kimliklerine eşlenir. Katalog kimlikleri ve kayıt şeması korunmuştur.

## Uygulanan

- 40 aktif ve 80 pasif için rehberin ad, hareket/tetik tarifi, ses tarifi, süreleri ve beş kümülatif görsel motifi profil verisinde bulunur.
- 40 aktif yeteneğin her birine farklı, çizilmiş ana poz bağlandı. Beş seviye için rehber motiflerinden üretilen 200 ayrı kare `SpriteFrames` kliplerine bağlandı; seviye kareleri kaynak `ability_levels` anahtarıyla çağrılır.
- 120 benzersiz çevrimdışı WAV üretildi. Aktif ses, doğrulanmış animasyon olayında çalınır. `W03` için gerçek animasyon olayında hasar ve ses çalıştırma testi vardır.
- Yeteneğin gerçek hasarı artık düğmeye basıldığı anda değil, animasyon profilinin olay zamanında uygulanır. Ekipman koşulu yeniden denetlenir.
- Kimlik eşleme, 600 seviye kaydı, 200 aktif seviye karesi ve 120 farklı WAV için otomatik doğrulama eklendi.

## Açık işler

- Beş seviye pozu, mevcut farklı aktif ana pozun çevresinde kümülatif motif görselleridir; her seviye için yeni bir beden anahtarı veya ayrı tam animasyon klibi değildir.
- Aktif yeteneklerin çözüm davranışı hâlen ortak alan hasarıdır; rehberde anlatılan tüm farklı hareket yörüngeleri/zemin etkileşimleri oyuna uygulanmış değildir.
- 80 pasif profilin 400 seviye motifi kaynak veride durur; pasif tetik olayları, her profile özgü sahne animasyonu, sesin runtime tetiklenmesi ve 400 runtime görsel kaynağı uygulanmamıştır.
- 40 aktifin her klibi ve 120 sesin tek tek runtime testi yapılmadı. Emülatörde temel menü/kat görüntülendi; sessiz emülatörde sesin işitilebilirliği doğrulanamadı.
- GitHub REVIEW gönderimi yapılamadı: yerel depoda `origin` remote’u ve `gh` aracı yok. Yerel `REVIEW/` inceleme klasörü oluşturuldu.

Test komutları ve durumu için `reports/ANIMATION_BIBLE_VALIDATION.md` dosyasına bakın.
