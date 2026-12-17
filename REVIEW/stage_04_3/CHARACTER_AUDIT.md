# Stage 04.3 — Karakter denetimi

## Kaynak ve üretim
Resmi 04.1 kahraman referansı `hero_reference.png` olarak korundu. Artık oyun çalışma zamanı `hero_v3` içeriklerini doğrudan yükler. `main.gd` içindeki eski yetenek seviyesi tam-gövde pozu kaldırıldı; yetenek kimliği/seviyesi ve mevcut motif/VFX korunurken beden pozu v3 denetleyicisinden seçiliyor. Envanter portresi de v3 portresine bağlandı.

Animasyon kaynakları 8 yönlü, 12 karelik ayrı poz atlaslarından üretildi (`art_source/hero/generated/turnbased/`). Pillow tabanlı işlem hattı hücreleri kırpıyor, şeffaf kenarları ayıklıyor ve tüm kareleri 96×96 sabit tuvalde (FeetAnchor 48,92) hizalıyor. Çalışma zamanı kareleri `SpriteFrames` içinde kaynak başına bir kez yükleyip saklıyor. Android paketindeki klasör keşfi yerine `ResourceLoader.exists()` kullanılması, eski Android animasyon yükleme hatasını düzeltti.

## Görsel inceleme
Emülatördeki gerçek sahnede kırmızı pelerin, kapüşon, gölgeli yüz/turkuaz gözler, kahverengi botlar ve ayak gölgesi görüldü (`hero_in_dungeon.png`). Kare kontak sayfaları sekiz yönü yan yana karşılaştırmaya izin veriyor. `feet_anchor_runtime.png` Android gerçek ekran görüntüsüdür. 74/81/89 piksel seçenekleri karşılaştırıldı; 81 px (%10 büyük) üretim seçeneği yapıldı.

## Bilinen sınırlamalar
- Kaynak atlasları elle kare çizimi yerine özgün üretilmiş sprite atlaslarından dilimlendi. Kareler ve yönler farklı piksellere sahip; bu, ayrı bir iskeletli kat animasyonu değildir.
- Ekipman katman bağlantı koordinatları profil metadata'sında mevcut; her silah için ayrı, tüm animasyon karelerine gerçek zamanlı bindirme bu aşamada tamamlanmadı. Silah pozları saldırı sprite'larına gömülü.
- Ölüm klibi 12 karelik çalışır; düşüşün ilk bölümü yönlü hit/çökme karelerinden, son bölümü diz çökme görselinden oluşturuldu. Silah düşürme görseli eklenmiştir ancak tüm silah türlerinde bağımsız fiziksel eşya görünümü doğrulanmadı.
- Yeni ölüm testi butonu eklenmiş son QA APK'sı Godot ana döngüsüne başladıktan sonra Android emülatörde beyaz kaldı; bu APK'da ölüm, asa ve son QA butonu doğrulanmadı (`ANDROID_TEST_RESULTS.md`). Önceki QA sürümünde melee ve yay senaryoları çalıştı.
