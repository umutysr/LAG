# L.A.G. • 05 • Unutulmuş Mahzenler ve savaş paneli

Luna, bu paketteki altı PNG’yi tek tek aç. Mevcut Godot projesinde aşağıdaki işi uygula, Android’de test et ve teslim et. Son bildirilen sürüm a94827c17e7ead1cd9f6684d12ce386528888f31. Güncel dalı ve AGENTS.md dosyalarını incele. İlerideki değişiklikleri geri alma. Önceki kayıtları ve kullanıcı dosyalarını koru. QA için ayrı paket ve ayrı kayıt alanı kullan.

## 1 • Önce tek bir ortak kontrol paneli kur

Dikey ekranın alt güvenli alanında soldan sağa tam beş düğme olacak.

1. Hızlı iksir. Adedi göster. Boşsa pasif kalsın.
2. Karakterin ilk aktif yeteneği.
3. Karakterin ikinci aktif yeteneği.
4. Manuel normal saldırı. Altın işlemeli çerçeve, diğerlerinden yaklaşık yüzde 12 büyük ve sağ başparmağa yakın.
5. Envanter. Açıp kapatmak tur harcamasın.

Yeni karakterde mevcut rastgele dağıtım kurallarıyla tam iki aktif ata. Kayıt yüklenince yeniden çekme. Üçüncü yuva, pasif düğmesi, joystick veya ayrı silah kısayolları ekleme. Görsellerdeki mavi girdap ve mor alev örnek ikonlardır. Gerçek yetenekleri ve ikonlarını veriden oku. Pasifleri mevcut tetikleyicilere bırak. Yetenekler kalan turu, yetersiz kaynağı ve eksik ekipmanı farklı işaretlerle göstersin. Uzun basma açıklamayı açsın ve bırakınca saldırı tetiklemesin. Panel dokunuşlarını haritaya aktarma. Her dokunma alanı en az 48 dp olsun.

Tek ana silah kuşanılır. Dördüncü düğme eldeki silahın ikonunu gösterir. Silahsızsa yumruk, yay kuşanınca yay, asa kuşanınca asa. Çantada taşımak yeterli olmaz. Silah değişince ikon, menzil ve iki yeteneğin koşullarını hemen yenile. Ekipman gerektirmeyen fiziksel yetenekleri koru. İkon tıklamak silah değiştirmesin.

## 2 • Manuel saldırıyı mevcut tur motoruna bağla

Her basışta güncel görüş alanında yaşayan, düşman ve erişilebilir hedefleri bul. Keşfedilmiş ama şu an görünmeyenleri ele. Mevcut görüş hattını ve çapraz köşe kurallarını kullan. En yakın hedefi Chebyshev uzaklığıyla seç. Eşitlikte geçerli en kısa yaklaşma rotası, sonra sabit varlık kimliği belirleyici olsun. Hedef yoksa düğmeyi soldur, tur harcama. Doğrudan düşmana dokunulduğunda o hedef önceliklidir.

Menzildeyse yerinden bir kez vur. Yakın dövüşte gerekirse komşu geçerli karoya yaklaş. Yay ve asada hedefe kadar yürüme. Mevcut konumdan vurabiliyorsa hareket etme, aksi halde en kısa geçerli rotada ilk menzil ve görüş sağlayan karoda dur. Her karo bir aksiyon, saldırı ayrı aksiyon. Her adımda hedef ve yol hâlâ geçerli mi kontrol et. Hedef ölürse veya görünmez olursa dur. Yeni zemin dokunuşu eski takip ve bekleyen saldırıyı iptal etsin. Tek basıştan en fazla bir vuruş çıksın. Basılı tutma otomatik savaş başlatmasın.

## 3 • Ortak zindan üretimi

Görseller birer kamera kesiti. Her kat giriş, çıkış, çok sayıda bağlı oda, yan kol, tuzaklar, ganimet ve 1–3 karo genişliğinde koridorlar içersin. Mevcut seed üretimini, oda sınıflarını, sekiz yönü, karo merkezini, 9–11 zoom aralığını ve varsayılan 10 karo genişliğini koru. Görseldeki perspektif veya karo sayısı çelişirse çalışan oyun ölçülerini kullan. Hero V3 ve son anatomi düzeltmesini koru. Düşman nüfusunu kat üretilirken sabitle. Ölülerin yerine yenisini üretme.

PNG’leri arka plan olarak yapıştırma. Zemin, kenar, köşe, duvar üstü, kapı, ön plan, büyük dekor, gölge, ışık, sis ve parçacıkları ayrı kaynaklar halinde üret. Mevcut Godot sürümüne uygun karo ve sahne sistemi kullan. Gerekli araçları kur, kaynak dosyaları ve yeniden üretim adımlarını sakla. Her katta ana simge bir kez yer alsın. Küçük odalarda aynı temaya ait farklı işlev ve düzenler kullan. Karo birleşimleri doğal, yürünebilir alanlar net, kapılar okunur olsun. Duvar veya ön plan kahramanı örttüğünde ilgili kısmı saydamlaştır. Nesne ayak izlerini navigasyon ve görüşle eşleştir. Ganimete temas gölgesi ve hafif ışık ekle.

Oyuncu beklerken su, sis, ateş ve kumaş hareket edebilir. Hasar, tuzak, düşman, bekleme süresi ve oyun saati sadece tur ilerlediğinde değişsin. Görsel sis görüş alanı dışında bilgi sızdırmasın. Harita dışı karanlık boşlukları koru. Metinleri Türkçe ve arayüzden üret. Görseldeki yazıları dokuya gömme.

## 4 • Beş katı ayrı ayrı tamamla

### 01_Mahzen.png • Zincirli Tanık
Uyanış odasını güvenli bırak. İlk büyük kavşakta soldaki gözü bağlı heykel ve paslı zincirler, soğuk pencere ışığı ve sıcak meşaleler görsel odağı kursun. Kuzeyde kırık kemerle lahit odasına, doğuda kilitli hücreye geçilsin. Paslı anahtar kapının erişilebilir tarafında olsun. Yosun, su damlası ve taş aralarındaki otlar kenarlarda kalsın. İlk tuzak çatlak döşemesiyle önceden sezilsin. Uzak damlama ve zincir gıcırtısı kullan.

### 02_Sarnic.png • Boğulmuş Sarnıç
Batıda ağır dönen bakır çark, yukarıda üç su ağzı ve taş kanallar. Kuru ana geçit, doğu köprüsü, taşmış depo ve alternatif bakım koridoru üret. Derin su ile yürünebilir sığ suyu kıyı çizgisi ve yansımayla ayır. Akıntı tuzağını köpükle haber ver. Çarkın sesi mesafeyle azalsın. Su üstünde kayan ışıklar düşmanı gizlemesin.

### 03_Arsiv.png • Kemik Arşivi
Kaburga kemerleri, kafatası nişleri, pirinç kandiller ve eriyen mumlar. Karşılıklı lahitlerin arasında geniş bir hat ve daha dar yan geçitler kur. Kayıt kürsüsü, gömü odası ve gizli niş farklı odalarda belirsin. Baskı taşını balmumu kırığıyla işaretle. Sayfalar kımıldasın, toz ışık huzmesinde süzülsün. Ana hikâyeyi bu aşamada açma.

### 04_Zindan.png • Asılı Hücreler
Uçurum üstünde kesişen taş köprüler, zincirli kafesler, makaralar ve parmaklıklı yan hücreler. Oyuncuya dar geçit ve daha uzun güvenli rota arasında seçim ver. Köprü kenarındaki boşluk yürünemez. Zincir kapanının tehlikeli karoları hasardan önce görünür olsun. Kafesler farklı ritimlerde hafifçe salınsın. Derinden gelen metal yankısı ve soğuk sis derinlik versin.

### 05_Esik.png • Beş Mühür Eşiği
Beşinci kat kendi keşif odalarını, tuzaklarını ve yan yollarını içerir. Son bölümde yırtık bordo halı, nöbetçi heykeller, kırık sütunlar ve beş ışıklı mühür taşıyan dev kapı olsun. Yan şapel ve muhafız salonu ayrı bölümler. Mühürler görsel motif, fazladan beş anahtar zorunluluğu ekleme. Kapıya yaklaştıkça ortam sesleri azalsın ve boğuk çan duyulsun. Oyuncu eşiği bilinçli olarak geçmeden karşılaşma başlamasın.

### 05_Boss.png • Çan Muhafızı
Aynı beşinci kat içinde ayrı arena. Kuzeyde parçalanmış çan, çevrede kırık sütunlar, ortada kare zemini örtecek kadar kalın olmayan pirinç halka. Güneyden giriş, kuzeyden çıkış. Tam hücum hattında kapı önüne oyuncu yerleştirme. Boss yaklaşık üç karo yüksekliğinde, çatlak bronz çan miğferli, zincirli ve ağır tokmaklı olsun. Baş üstündeki ince can barı oyuncu HUD’ını kapatmasın. Mevcut boss kimliği ve ödül akışını koru. Aşağıdaki hareketleri bu karşılaşmaya özgü uygula.

- Tokmak darbesi. Omuz gerilir, tokmak kalkar. Önündeki üç karoluk hattı çatlayan taş ve kor rengi izlerle bir oyuncu turu önceden haber ver. Sonra ağır temas, taş kırıntıları ve toparlanma.
- Zincir savuruşu. Zincir önce gerilir. Yakın halkada kaçış boşluğu bırakan bir yay çiz, tehdidi bir tur önceden göster. Gerçek vuruş yalnız işaretli karolara uygulansın.
- Çan yankısı. Can yarıya düşünce miğfer çatlağı parlar. İçten dışa tur tur ilerleyen halkayı zemindeki pirinç çizgilerle göster. Bir sonraki tehlike ve güvenli karo okunabilsin. Kaçınılmaz saldırı birleşimlerini engelle.

Gerçek zaman beklemek boss saldırısını sonuçlandırmasın. Her saldırının hazırlık, temas ve toparlanma çizimleri ayrı olsun. Hasarı tek kez uygula. Yenilgide tokmak düşsün, miğferdeki ışık sönsün, çıkış açılsın. Kayıt yükleyince ölü boss geri gelmesin. Diğer biyomların bosslarını değiştirme.

## 5 • Kabul ve teslim

Tüm altı sahneyi tamamla. Tek örnek oda veya renk değişikliğiyle işi kapatma. Her kat için en az 200 seed ile erişilebilirlik, anahtar-kapı sırası, doğma güvenliği ve tuzak yerleşimini kontrol et. Eski kaydın bir kopyasıyla yükleme uyumluluğunu doğrula. İki aktif, tek silah, ekipman değişimi, görüş, eşit uzaklıktaki hedefler, uzak saldırı, iptal ve tur maliyetlerini test et. Bossu girişten çıkışa kadar oyna. Hazırlıkta kayıt yüklemeyi ve 60 saniye komutsuz beklemeyi doğrula.

Android’de 9:16, 9:19.5 ve 9:20 ekranları, 9/10/11 karo ve HUD dokunma sınırlarını dene. On dakika motor kare sürelerini normal ve yoğun efektli sahnelerde ölç. Ortalama, P1 düşük, p95/p99 ve bellek raporla. Düşük kalite ayarında dekoru azaltırken tehdit işaretlerini koru. ./test.sh çalıştır.

REVIEW/stage_05 altında her PNG için aynı sırada referans ve gerçek Android görüntüsü, her katın tam rota şeması, her kattan canlı keşif kaydı, boss savaşı videosu, panel ve silah geçiş testi, performans ve eksiklerin raporunu sun. Statik görselleri video kanıtı sayma. LAG_05_ForgottenVaults.apk oluştur, imzasını doğrula, izole emülatöre kur. Ana menü, müzik ve karakter anatomisini değiştirme. İlgili dosyaları commit edip main’e gönder, uzak HEAD’i doğrula. 06’ya geçme.
