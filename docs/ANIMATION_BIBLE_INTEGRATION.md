# ANIMATION_BIBLE entegrasyon durumu

Kaynak rehber proje kökündeki [`ANIMATION_BIBLE.md`](../ANIMATION_BIBLE.md) dosyasıdır. Üretim profilleri `game/resources/catalogs/ability_animation_profiles.json` dosyasına rehberden alınır. Proje içindeki okçu `A01–A10` kimlikleri rehber `R01–R10` kimliklerine; proje `AP01–AP20` kimlikleri rehber `RP01–RP20` kimliklerine eşlenir. Katalog kimlikleri ve kayıt şeması korunmuştur.

## Uygulanan

- 40 aktif ve 80 pasif için rehberin ad, hareket/tetik tarifi, ses tarifi, süreleri ve beş kümülatif görsel motifi profil verisinde bulunur.
- 40 aktif yeteneğin her birine farklı, çizilmiş ana poz bağlandı. Beş seviye için rehber motiflerinden üretilen 200 ayrı kare `SpriteFrames` kliplerine bağlandı; seviye kareleri kaynak `ability_levels` anahtarıyla çağrılır.
- 120 benzersiz çevrimdışı WAV üretildi. Aktif ses, doğrulanmış animasyon olayında çalınır. `W03` için gerçek animasyon olayında hasar ve ses çalıştırma testi vardır.
- Yeteneğin gerçek hasarı artık düğmeye basıldığı anda değil, animasyon profilinin olay zamanında uygulanır. Ekipman koşulu yeniden denetlenir.
- 80 pasif için 400 birikimli motif karesi üretildi. Profile eklenen `runtime_event`, yalnız pasif yuvada ve ekipman koşulu sağlandığında animasyon/ses başlatır. Hareket, kombolu isabet, öldürme, düşük can, hasar önleme, dash, loot, element etkileri ve ekipman değişimi gibi mevcut kaynak olayları bağlandı.
- Otomatik runtime kapsam testi 40 aktifin beş aşamasını her seviyede (1000 aşama kontrolü) ve 80 pasifin her beş motifini (400 aşama kontrolü) oyun sahnesinde dener; temas ve ayrı ses kaynaklarını da doğrular.
- Kimlik eşleme, 600 seviye kaydı, 200 aktif seviye karesi ve 120 farklı WAV için otomatik doğrulama eklendi.

## Açık işler

- Aktif klipler hazırlık, rüzgâr, özgün temas, takip ve toparlanma aşamalarından oluşur; hazırlık/takip/toparlanma kareleri ortak, temas pozu yeteneğe özgüdür. Beş seviyenin her birinde motif ayrıntıları değişir; bu, her seviye için yeni tam beden animasyonu değildir.
- Aktif yeteneklerin çözüm davranışı hâlen ortak alan hasarıdır; rehberde anlatılan farklı hedefleme/mermi/alan geometrileri, benzersiz beden hareketleri ve zemin etkileşimleri oyuna uygulanmış değildir.
- Her pasifin mekanik koşulu henüz oyunda yok: test event etiketlerini dispatcher'dan doğrudan çalıştırır, ancak projectile pierce, elemental chain, resurrection, luck veya resistance gibi olaylar mevcut gameplay'de üretilmediğinde animasyon doğal koşulda tetiklenmez.
- Aktif yeteneklerin karakter pozu ve zamanlaması farklı olsa da temas sonrası oyun etkisi hâlen ortak alan hasarıdır; özgün saldırı geometrileri ve rehberdeki tüm çevresel tepkiler eksiktir.
- Godot kapsam testi 40×5 aktif klip fazlarını ve 80×5 pasif görsel/ses akışını dener. Emülatörde tüm klipleri izleyen kayıt yoktur; sessiz emülatörde sesin işitilebilirliği doğrulanamadı.
- GitHub REVIEW gönderimi yapılamadı: yerel depoda `origin` remote’u ve `gh` aracı yok. Yerel `REVIEW/` inceleme klasörü oluşturuldu.

Test komutları ve durumu için `reports/ANIMATION_BIBLE_VALIDATION.md` dosyasına bakın.
