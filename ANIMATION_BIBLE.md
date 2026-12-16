# L.A.G. | Animasyon yönetimi ve üretim kataloğu

Bu belgeyi mevcut proje içinde uygula. Zindanın onaylı sanatını, dokunarak hareketi, hedef menzilini, yetenek kimliklerini ve kayıtları koru. Kodda farklı bir kimlik varsa aşağıdaki tasarım koduna eşle. Proje dosyalarını Luna düzenlesin ve testleri Luna çalıştırsın.

## Okuma ve uygulama

- Aktiflerde iki sayı milisaniye olarak toplam karakter hareketini ve hazırlığın bitip etkinin çıktığı anı gösterir. Örneğin 720 / 340, 340. ms'de temas ve 720. ms'de boş duruş demektir. Mermilerde ikinci sayı bırakıştır. Hasar gerçek çarpışmada, gecikmeli alanlarda gerçek inişte, çoklu vuruşlarda her doğrulanmış temasta oluşur. Görsel süreleri mevcut oynanışa ölçekle. Hasarı animasyondan ikinci defa verme.
- İlk bölümde ağırlık aktarımı, etkin karede net silüet, sonda dengeye dönüş çiz. Sekiz yönü ve ekipman katmanlarını aynı ayak merkezine bağla. Görsel efektleri kapatınca da hareket okunmalı. Sabit resmi sallama. Pelerin ana pozun 1–2 çizim karesi ardından yetişsin.
- Beş görsel aşama birikimlidir. 1 temel biçim, 2–4 ek ayrıntı, 5 kapanış motifi. Her seviye ayrı görünmeli. Ek izler hayali hedef, fazladan hasar, hayali kopya ya da oynanış alanından geniş bir tehlike yaratmasın.
- R01–10 için kuşanılmış yay şart. W01/02/06/08/10, S02/04/07/09/10 ve M01/03/04/08/09 için mevcut ekipman koşullarını kontrol et. Eşya yoksa yalnız kilit simgesi oynasın. Diğer aktiflerin elde eşya olmadan kullanılan pozunu çiz. Klon ve sinerjiler bu kuralları atlayamaz.
- Pasiflerde belirtilen tetikler tasarım önerisidir. Mevcut gerçek mekanik farklıysa efekti doğru olaya bağla ve eşleme farkını raporla. Bonus etkisizken oynatma. Kalıcı özellikte edinme, yükseltme ve pasiften aktife geçiş anını kullan. Her karede tekrar etme. Pasifler mevcut yürüyüşü veya saldırıyı kesmesin.
- Pasiflerin edinme anında ikonun oyma çizgileri 180 ms içinde dolsun, son 240 ms içinde ilgili motif karaktere taşınsın. Aşağıdaki süreler savaş içi tetik içindir. İlk %20 belirme, sonraki %35 ana hareket, son %45 sönme. Durum sürüyorsa küçük durum simgesi kalsın. Pasifler kamerayı oynatmasın. Aynı kaynaktan 350 ms içinde gelen tekrarları birleştir. Dirilme ve ölüm önleme önceliklidir.
- Kamera normal atışlarda sabit kalsın. Ağır temasta en fazla iki mantıksal piksel yönlü darbe ve 90 ms içinde dönüş kullan. Yakınlaşma sadece özel hareketlerde en fazla %3 olsun. Hareket azaltma seçeneğinde ikisini de kapat. Kamera dokunma koordinatlarını kaydırmasın. Kısa ışıklar yakın zemini etkilesin. Duvar ötesi, gizli oda ve sis içindeki görünmez hedefleri açığa çıkarma.
- Sesleri ana olayla eşle. Aynı anda tetiklenen pasiflerde en belirgin tek vurguyu duyur. Bu belge hasar, sersemletme veya ölümsüzlük değerlerini değiştirmez.

## Savaşçı · Aktifler

### W01 · Deprem Darbesi

**Hareket · 720 / 340 ms**  
Ağırlığını geriye verip öne çöker. Temasta zeminin iki dudağı sırayla yükselir, taşlar arkadan öne düşer. Ses olarak taş kırılması kullan.

**1** kehribar yarık → **2** kenarda çakıl → **3** dallı çatlak → **4** yükselen levhalar → **5** sonda çöken taş kemer

### W02 · Çelik Kasırga

**Hareket · 840 / 210 ms**  
Ön ayağını sabitleyip omzuyla dönüşü başlatır. Pelerin geriden yetişir, ayaklar frenlerken iz spiral halinde söner. Ses olarak metal uğultusu kullan.

**1** gümüş yay → **2** kesik uçlar → **3** ikinci sarmal → **4** merkezde toz gözü → **5** dilimlere ayrılan çelik çember

### W03 · Öfke Patlaması

**Hareket · 480 / 240 ms**  
Omuzları kapanır, göğüs açılınca kırmızı basınç dalgası pelerini kaldırır. Süre sonunda omuzlar gevşer. Ses olarak çift kalp vuruşu kullan.

**1** kızıl nabız → **2** ısı çizgisi → **3** omuzda kor → **4** çift ritim → **5** arkada kükreyen kor maskesi

### W04 · Titan Sıçrayışı

**Hareket · 1050 / 680 ms**  
Çömelip yükselir, gölge zeminde küçülür. İnişte dizler bükülür ve taş katmanları dışa kalkar. Havada duvar geçişi üretme. Ses olarak derin gümbürtü kullan.

**1** toprak halkası → **2** havada toz → **3** altın topuk izi → **4** çift basınç dalgası → **5** kısa süreli dev ayak mührü

### W05 · Sarsılmaz Duruş

**Hareket · 420 / 180 ms**  
Ayaklar açılır, kollar gövdeyi kapatır. Korunan her darbede yere doğru kısa bir dalga iner. Ses olarak tok taş sesi kullan.

**1** gri taban → **2** çatallı kök → **3** dizlerde levha → **4** omuzdan yere hat → **5** arkada granit sütunlar

### W06 · Hilal Darbesi

**Hareket · 590 / 260 ms**  
Gövde yana döner, açılırken ince hilal elden ayrılır. Yay ucundan çözülüp zemine ışık bırakır. Ses olarak ince ıslık kullan.

**1** fildişi hilal → **2** altın kenar → **3** arkadan kırık iz → **4** uçlarda yıldız → **5** iki ucun ay diski çizmesi

### W07 · Savaş Çığlığı

**Hareket · 660 / 300 ms**  
Baş önce eğilir, nefes alırken göğüs genişler. Çığlıkta halka duvarlara değdiği yerde kırılır. Ses olarak yankılı haykırış kullan.

**1** bakır halka → **2** toz çizgisi → **3** titreşen rünler → **4** kesik yankılar → **5** halka içinde aslan silüeti

### W08 · Kızıl Fırtına

**Hareket · 920 / 190 ms**  
Kısa adımlarla sağ ve sol omuz sırayla öne gelir. Gerçek temaslarda çapraz izler birikir, bitişte gövde durulur. Ses olarak hızlanan davul kullan.

**1** kızıl çizik → **2** turuncu uç → **3** çapraz örgü → **4** kor girdabı → **5** tek karelik kızıl taç

### W09 · Demir Duvar

**Hareket · 520 / 230 ms**  
Önkollar yan yana kalkar. Yerden çıkan ışık blokları birbirine kilitlenir, süre sonunda sırayla aşağı iner. Ses olarak sürgü tıkırtısı kullan.

**1** füme blok → **2** parlak derz → **3** ikinci sıra → **4** darbe alan blokta dalga → **5** kale kapısı kabartması

### W10 · Son Hüküm

**Hareket · 800 / 510 ms**  
Bir an sabit kalır, omuzlar yükselir ve hızla alçalır. Hedef üzerindeki dikey damga temasta kapanır. Ölüm efekti yalnız öldürmede. Ses olarak çan darbesi kullan.

**1** altın çizgi → **2** iki yatay çentik → **3** terazi motifi → **4** inen ışık sütunu → **5** kapanan mahkeme mührü

## Okçu · Aktifler

### R01 · Çoklu Ok

**Hareket · 480 / 220 ms**  
Gövde yana açılır, yay bırakışta geri esner. Gerçek mermiler yelpaze çizer, temas uçlarında tüyler savrulur. Ses olarak katmanlı vınlama kullan.

**1** yeşil iz → **2** uçta beyaz nokta → **3** tüylü kuyruk → **4** yelpaze perdesi → **5** kanat biçimli çıkış parlaması

### R02 · Ok Yağmuru

**Hareket · 860 / 310 ms**  
Diz hafif kırılır, yay yukarı kalkar. Zeminde noktalı alan belirir, gecikmeli gölgelerden sonra oklar iner. Ses olarak yükselen ıslık ve pıtırtı kullan.

**1** turkuaz noktalar → **2** bulut gölgesi → **3** düşüş çizgileri → **4** zeminde sekme → **5** üstte açılan göksel kemer

### R03 · Hayalet Ok

**Hareket · 550 / 280 ms**  
Nefesle birlikte yay saydamlaşır. Mermi geçerli her hedefi geçerken bir an negatif silüet bırakır, duvarda söner. Ses olarak cam sürtünmesi kullan.

**1** soluk mavi çekirdek → **2** duman kuyruk → **3** çift kontur → **4** silüet yankısı → **5** hayalet kuş izi

### R04 · Avcı İşareti

**Hareket · 450 / 210 ms**  
Yay hedefe döner. Hedefin çevresinde dört parça birleşir, işaret ayak halkasının üstünde kalır. Ses olarak kısa kuş çağrısı kullan.

**1** sarı çentik → **2** karşı çentik → **3** göz bebeği → **4** nabızlanan iris → **5** şahin arması

### R05 · Patlayıcı Ok

**Hareket · 560 / 270 ms**  
Omuz geri çekilir, uçta ışık sıkışır. Temasta kıvılcım içe büzülür, ardından dışa patlar. Ses olarak çıt ve bas patlaması kullan.

**1** turuncu çekirdek → **2** kor kuyruğu → **3** parçalı halka → **4** duman kubbesi → **5** çiçek gibi açılan patlama

### R06 · Rüzgâr Adımı

**Hareket · 580 / 230 ms**  
Pelerin öne savrulurken gövde geriye sıçrar, havada bırakış olur. Ayaklar gerçek varışta tozu süpürür. Ses olarak ters esinti kullan.

**1** nane çizgisi → **2** ayak girdabı → **3** ince tüy → **4** çift hava şeridi → **5** kanat biçimli iniş izi

### R07 · Sekme Oku

**Hareket · 500 / 220 ms**  
Bilek dışa açılır. Her geçerli yön değişiminde havada küçük bir köşe parlar, eski hat hızla silinir. Ses olarak yükselen notalar kullan.

**1** limon çizgi → **2** köşe kıvılcımı → **3** elmas düğüm → **4** ışıklı zikzak → **5** sonda katlanan yıldız

### R08 · Kartal Gözü

**Hareket · 460 / 250 ms**  
Baş eğilir, bakış doğrultusuna ince ışık süzülür. Hedef çevresindeki iris odaklanır, kamera yerinde kalır. Ses olarak keskin tiz nota kullan.

**1** altın göz → **2** kaş çizgisi → **3** daralan iris → **4** mercek parıltısı → **5** kartal başı gölgesi

### R09 · Ruh Oku

**Hareket · 580 / 260 ms**  
Gövde gerilir, soluk bir çekirdek ayrılır. Yalnız kaynak kazanılmışsa ince şerit hedeften göğse döner. Ses olarak ters çan kullan.

**1** eflatun kıvılcım → **2** inci izi → **3** dönüş ipliği → **4** çift sarmal → **5** göğüste kapanan nilüfer

### R10 · Göksel Yay

**Hareket · 980 / 620 ms**  
Ayaklar sabitlenir, kuşanılmış yayın çevresinde büyük ışık kaburgaları açılır. Bırakışta arkaya esneyip söner. Ses olarak derin tel akoru kullan.

**1** gök mavisi kenar → **2** ışık tozu → **3** kaburgalı kemer → **4** yıldız dizisi → **5** gök kubbe şeklinde dalga

## Suikastçı · Aktifler

### S01 · Gölge Geçişi

**Hareket · 380 / 170 ms**  
Gövde öne kapanır, ayak gölgesine karışır. Geçerli varışta önce gözler ardından pelerin belirir. Ses olarak ters fısıltı kullan.

**1** mor leke → **2** kömür izi → **3** kırık silüet → **4** iki uçta mühür → **5** katlanan gölge kapısı

### S02 · Hayalet Dansı

**Hareket · 880 / 190 ms**  
Bir omuz alçalır. Gerçek hedef sırasıyla her noktada farklı poz donar, sonra tek bedende toplanır. Ses olarak kesik tel dizisi kullan.

**1** menekşe iz → **2** ince çizik → **3** poz yankısı → **4** hedefler arası örgü → **5** kapanan hayalet yelpazesi

### S03 · Görünmezlik

**Hareket · 510 / 260 ms**  
Pelerini gövdeye sarar. Ayaktan başa doğru silinir, oyuncu kendini ince kesik konturdan izler. Çıkışta dikiş açılır. Ses olarak boğuk nefes kullan.

**1** füme kontur → **2** dalgalı kenar → **3** cam kırılması → **4** duman dikişi → **5** sönen ay örtüsü

### S04 · Ölüm İşareti

**Hareket · 440 / 200 ms**  
El kapanır, hedefte mürekkepli işaret açılır. Biriken hasar dilimleri doldurur, çözülmede merkeze çöker. Ses olarak damga ve tik kullan.

**1** bordo nokta → **2** çapraz çizgi → **3** dilimli halka → **4** kırılan zincir → **5** kapanan siyah güneş

### S05 · Gölge Klonu

**Hareket · 610 / 310 ms**  
Karakter yana esner, gölgesi zeminden doğrulur. Kopya gerçek donanımı taşır, biterken kâğıt gibi katlanır. Ses olarak çift adım kullan.

**1** mor ikiz → **2** ayrı gölge → **3** hareket gecikme izi → **4** parçalı kenar → **5** kopyada tutulma halesi

### S06 · Karanlık Sis

**Hareket · 720 / 300 ms**  
El zemine süzülür. Alçak duman kıvrılarak yayılır, sınırda göz biçimli boşluklar kapanır. Ses olarak kuru hışırtı kullan.

**1** indigo buğu → **2** dönen kenar → **3** göz yarıkları → **4** alçak dalgalar → **5** kapanan perde

### S07 · Zehirli Dokunuş

**Hareket · 470 / 230 ms**  
Parmaklardan kuşanılmış eşyaya parlak damlalar akar. Temasta hedefte kabarcık belirir, süre dolunca kurur. Ses olarak asit cızırtısı kullan.

**1** yeşil damla → **2** kılcal çizgi → **3** baloncuklar → **4** ince buhar → **5** yılan biçimli şerit

### S08 · Gece Yarısı

**Hareket · 760 / 360 ms**  
Baş yukarı kalkar, ayak altında ay gölgesi açılır. Etkilenenlerin gölgeleri hareketlerinin gerisinde kalır. Ses olarak uzak gece çanı kullan.

**1** lacivert disk → **2** gümüş kenar → **3** ay evreleri → **4** uzamış gölgeler → **5** tam tutulma

### S09 · Sonsuz Kombinasyon

**Hareket · 480 / 160 ms**  
Her doğrulanmış temas sonrası karşı omuz öne geçer. Kesintide yarım kalan şerit düşer. Süre her halka içindir. Ses olarak ritmik tık kullan.

**1** mor kıvrım → **2** çift düğüm → **3** sekiz izi → **4** örülen şerit → **5** sonsuzluk mührü

### S10 · Sessiz Hüküm

**Hareket · 650 / 410 ms**  
Çömelip bir an donar. İşaretli hedefte iki ince çizgi buluşur, pelerin arkadan kapanır. Ses olarak anlık sessizlik ve çıt kullan.

**1** beyaz çizgi → **2** mor alt iz → **3** ince yarık → **4** dağılan tüyler → **5** çatlayan kuzgun arması

## Büyücü · Aktifler

### M01 · Ateş Topu

**Hareket · 620 / 340 ms**  
Avuçlar arasında kor döner, gövde açılınca ayrılır. Temasta alev kabuğu dışa soyulur. Ses olarak körük ve puf kullan.

**1** turuncu kor → **2** alev dili → **3** spiral kuyruk → **4** ısı dalgası → **5** mini güneş tacı

### M02 · Alev Halkası

**Hareket · 640 / 280 ms**  
Kollar iki yana açılır, ayak tabanından dışa alev yürür. Arkasında soğuyan kül kalır. Ses olarak dairesel uğultu kullan.

**1** bakır çember → **2** çift kenar → **3** alev dişleri → **4** kor yazısı → **5** anka kanatları

### M03 · Buz Mızrağı

**Hareket · 700 / 390 ms**  
Bilek çevresinde kristaller birleşir, ileri uzanırken tek sivri forma geçer. Temasta prizmalara ayrılır. Ses olarak kristal çatlaması kullan.

**1** buz mavisi prizma → **2** kırağı izi → **3** yan kristaller → **4** don çiçeği → **5** altı kollu kristal taç

### M04 · Zincir Yıldırım

**Hareket · 510 / 230 ms**  
Odak yukarı kalkar. İlk boşalmadan sonra her geçerli hedefte kısa çatallı hat belirir, sırayla söner. Ses olarak elektrik çıtırtısı kullan.

**1** mavi çizgi → **2** beyaz öz → **3** yan kıvılcım → **4** düğüm parlaması → **5** son hedefte fırtına gözü

### M05 · Ruh Kasırgası

**Hareket · 850 / 320 ms**  
Göğüsten çıkan ruhlar kolların dönüşünü izler. Spiral yükselip ince ipliklere ayrılır. Ses olarak koro nefesi kullan.

**1** leylak şerit → **2** ışık tanesi → **3** çift helis → **4** ruhsal yüzler → **5** yükselen ruh kubbesi

### M06 · Ruh Kalkanı

**Hareket · 590 / 280 ms**  
Avuçlar birleşir, ışık parçaları gövdeyi sarar. Emilen hasarda yerel dalga görünür, kalan güce göre çatlar. Ses olarak cam akoru kullan.

**1** camgöbeği yay → **2** altıgen yüzey → **3** dönen parçalar → **4** ışıklı çatlak → **5** açılan koruyucu kanatlar

### M07 · Zehir Bulutu

**Hareket · 690 / 300 ms**  
Eller alçalır, zeminde kabarcıklar açılır. Bulut alçaktan yayılıp dıştan içe incelir. Ses olarak ıslak fokurtu kullan.

**1** asit yeşili pus → **2** sarı kabarcık → **3** spor kümeleri → **4** damarlı sınır → **5** mantar şapkası girdabı

### M08 · Meteor Yağmuru

**Hareket · 1100 / 450 ms**  
Odak göğe kalkar, zeminde yaklaşan gölgeler büyür. Her gerçek inişte taş ve kor ayrı hızlarda dağılır. Ses olarak uzak gürleme ve gümbürtü kullan.

**1** kehribar hedef → **2** düşüş izi → **3** kor halkası → **4** havada rünler → **5** parçalanan gök mührü

### M09 · Kara Delik

**Hareket · 920 / 410 ms**  
Kollar açılıp sıkışır, hedefte ters dönen halkalar kurulur. Toz merkeze akar, son anda çekirdek kapanır. Ses olarak kalın vakum sesi kullan.

**1** mor çekirdek → **2** ince yörünge → **3** taş halkası → **4** hafif kırılma → **5** ters doğan tutulma

### M10 · Zaman Kırılması

**Hareket · 810 / 380 ms**  
Parmaklar açılır, saat parçaları etrafa yayılır. Etkilenenlerin geçmiş pozları gecikmeli silinir. Bitişte parçalar geri akar. Ses olarak ters tik tak kullan.

**1** gümüş ibre → **2** zaman çentikleri → **3** kırık kadran → **4** askıda kum → **5** ters dönen iki saat

## Savaşçı · Pasifler

### WP01 · Demir Deri

**Tetik ve hareket · 320 ms**  
Hasar azaldığında omuzdan bele metal parıltısı iner. Ses olarak tok çınlama kullan.

**1** gri pul → **2** iki pul → **3** örgü → **4** çelik yansıma → **5** kapanan plaka

### WP02 · Titan Gücü

**Tetik ve hareket · 360 ms**  
Fiziksel bonus uygulandığında ayaktan dışa zemin dalgası gider. Ses olarak bas kullan.

**1** sarı çatlak → **2** taş kırığı → **3** ikinci dalga → **4** havalanan toz → **5** dev izi

### WP03 · Savaş Tutkusu

**Tetik ve hareket · 420 ms**  
Çatışma bonusunda göğüsten kollara kor yürür. Ses olarak nefes kullan.

**1** kızıl nokta → **2** damar → **3** bilek halkası → **4** omuz kıvılcımı → **5** alev kalbi

### WP04 · Öfke Birikimi

**Tetik ve hareket · 380 ms**  
Yük artınca bel çevresindeki bir dilim dolar. Ses olarak davul kullan.

**1** turuncu çentik → **2** kızgın uç → **3** yay → **4** dönen dişler → **5** volkan tacı

### WP05 · Güçlü Kalp

**Tetik ve hareket · 320 ms**  
Can üst sınırı artınca kalp simgesi genişleyip bara oturur. Ses olarak nabız kullan.

**1** pembe öz → **2** dış hat → **3** çift atım → **4** ışık damarı → **5** yakut kalp

### WP06 · Sarsılmaz

**Tetik ve hareket · 360 ms**  
Savrulma önlenince ayaklar taşla kenetlenir. Ses olarak tok klik kullan.

**1** bej taban → **2** çakıl → **3** taş diş → **4** kaya izi → **5** taban mührü

### WP07 · Son Direniş

**Tetik ve hareket · 420 ms**  
Düşük can eşiğine girerken pelerin altından ışık yükselir. Ses olarak ağır atım kullan.

**1** bordo köz → **2** kısa dalga → **3** parlayan etek → **4** kor kanadı → **5** alev silüeti

### WP08 · Çelik İrade

**Tetik ve hareket · 380 ms**  
Kontrol etkisi kısalınca baş çevresindeki bağ kopar. Ses olarak zincir sesi kullan.

**1** gümüş halka → **2** çatlak → **3** kırık bağ → **4** parça yağışı → **5** dağılan pranga

### WP09 · Dayanıklılık

**Tetik ve hareket · 320 ms**  
Dayanıklılık bonusu devreye girince omuzdan buhar çıkar. Ses olarak soluk kullan.

**1** beyaz buğu → **2** ince akış → **3** çift akış → **4** dönen pus → **5** soğuk hale

### WP10 · Ezici Güç

**Tetik ve hareket · 360 ms**  
Savunma kırıldığında hedef simgesi içe çöker. Ses olarak taş çıtırtısı kullan.

**1** sarı yarık → **2** çatlak ağ → **3** ufalanan köşe → **4** düşen plaka → **5** kırık burç

### WP11 · Savaş Ustası

**Tetik ve hareket · 420 ms**  
Uyumlu eşya takılınca elde ustalık damgası döner. Ses olarak metal nota kullan.

**1** bronz çizgi → **2** çift çizgi → **3** çentikli halka → **4** oyma rün → **5** usta arması

### WP12 · Karşılık

**Tetik ve hareket · 380 ms**  
Karşı etki tetiklenince temas ışığı yön değiştirir. Ses olarak ters çın kullan.

**1** beyaz kıvrım → **2** ok ucu → **3** yansıma → **4** çift dönüş → **5** ayna yıldızı

### WP13 · Kan Hırsı

**Tetik ve hareket · 320 ms**  
Öldürme bonusunda kızıl çizgiler sırttan öne akar. Ses olarak boğuk vuruş kullan.

**1** kırmızı benek → **2** şerit → **3** çift şerit → **4** omuz izi → **5** kızıl pençe

### WP14 · Koruyucu Ruh

**Tetik ve hareket · 360 ms**  
Koruma başlarken arkadan soluk bir silüet sarar. Ses olarak koro kullan.

**1** mavi yay → **2** parmak izi → **3** avuç → **4** omuz silüeti → **5** koruyucu figür

### WP15 · Hasar Emilimi

**Tetik ve hareket · 420 ms**  
Emilen darbede ışık temas noktasından merkeze büzülür. Ses olarak vakum kullan.

**1** mor kıvılcım → **2** dairesel iz → **3** üç iplik → **4** düğüm → **5** sönen kristal

### WP16 · Kırılmaz Zırh

**Tetik ve hareket · 380 ms**  
Zırh bonusunda gövde üzerindeki derzler kapanır. Ses olarak perçin tıkı kullan.

**1** füme şerit → **2** çift perçin → **3** levha → **4** örtüşen sıralar → **5** kale kabartması

### WP17 · Ölümsüz İrade

**Tetik ve hareket · 670 ms**  
Ölümcül hasar gerçekten engellenirse baş üstünde ip kopmadan gerilir. Ses olarak yaylı nota kullan.

**1** altın ip → **2** ışık düğümü → **3** çift bağ → **4** halat → **5** parlayan kader örgüsü

### WP18 · Dev İradesi

**Tetik ve hareket · 360 ms**  
Direnç kontrolü başarıldığında arkada büyük gölge doğrulur. Ses olarak uğultu kullan.

**1** toprak gölge → **2** omuz hattı → **3** uzun kol → **4** dev başı → **5** dağ silüeti

### WP19 · Savaş Ritmi

**Tetik ve hareket · 420 ms**  
Ardışık darbe eşiğinde ayak çevresinde vuruş işaretleri yanar. Ses olarak ritim kullan.

**1** bakır tik → **2** karşı tik → **3** ritim yayı → **4** eş zamanlı dalga → **5** davul derisi

### WP20 · Yenilmezlik

**Tetik ve hareket · 480 ms**  
Geçici dokunulmazlıkta dış çizgi kapanır, bittiği karede kaybolur. Ses olarak çan kullan.

**1** altın kontur → **2** köşe ışığı → **3** dönen mühür → **4** güneş ışını → **5** taçlı güneş

## Okçu · Pasifler

### RP01 · Keskin Göz

**Tetik ve hareket · 320 ms**  
İsabet bonusu uygulanınca hedef halkası daralır. Ses olarak tik kullan.

**1** yeşil nokta → **2** çentik → **3** iris → **4** mercek → **5** keskin göz

### RP02 · Rüzgârın Hızı

**Tetik ve hareket · 360 ms**  
Hız bonusunda omuzlardan geriye esinti çıkar. Ses olarak esinti kullan.

**1** turkuaz çizgi → **2** çift iz → **3** hava şeridi → **4** kıvrım → **5** rüzgâr kanadı

### RP03 · Uzak Mesafe

**Tetik ve hareket · 420 ms**  
Mesafe bonusu alan merminin son bölümü uzar. Ses olarak ıslık kullan.

**1** sarı uç → **2** ince hat → **3** mesafe çentikleri → **4** uzun iz → **5** ufuk yayı

### RP04 · Delici Güç

**Tetik ve hareket · 380 ms**  
Her doğrulanmış geçişte arkada delikli disk açılır. Ses olarak cam tıkı kullan.

**1** beyaz delik → **2** ince halka → **3** çatlak → **4** dönen disk → **5** prizma

### RP05 · Avcı Sezgisi

**Tetik ve hareket · 320 ms**  
Geçerli tehdit algısında kahramanın yanında işaret titrer. Ses olarak yaprak kullan.

**1** zeytin benek → **2** kıvrık iz → **3** dalgacık → **4** kulak biçimi → **5** ormanın gözü

### RP06 · Seri Atış

**Tetik ve hareket · 360 ms**  
Hızlı atış dizisi başlarken yay kenarında ışık koşar. Ses olarak hızlı tel kullan.

**1** nane ışığı → **2** iki uç → **3** çentik dizisi → **4** akış → **5** ışık tarağı

### RP07 · Kusursuz Odak

**Tetik ve hareket · 420 ms**  
Sabit durma bonusunda yay çevresi içe odaklanır. Ses olarak tek nota kullan.

**1** açık mavi yay → **2** simetrik çizgi → **3** çapraz hat → **4** iris → **5** tek yıldız

### RP08 · Şahin Bakışı

**Tetik ve hareket · 380 ms**  
Görüş bonusu açılınca keşfedilmiş sınırda gölge gezinir. Ses olarak kuş sesi kullan.

**1** kehribar tüy → **2** iki tüy → **3** kanat ucu → **4** uzun gölge → **5** şahin silüeti

### RP09 · Rüzgâr Adımları

**Tetik ve hareket · 320 ms**  
Hareket bonusunda topuk arkasına hafif girdap bırakır. Ses olarak hışırtı kullan.

**1** mint tozu → **2** iz → **3** dönen yaprak → **4** minik girdap → **5** tüy adımı

### RP10 · Hızlı Hazırlık

**Tetik ve hareket · 360 ms**  
Hazırlık süresi gerçekten kısalınca bilekte kadran kapanır. Ses olarak klik kullan.

**1** gümüş tik → **2** ince yay → **3** iki ibre → **4** hız çizgisi → **5** katlanan saat

### RP11 · Çift Vuruş

**Tetik ve hareket · 420 ms**  
İkinci isabet onaylandığında küçük yankı hedefe döner. Ses olarak çift tık kullan.

**1** sarı nokta → **2** ikiz parıltı → **3** çift yay → **4** çapraz dalga → **5** ikiz yıldız

### RP12 · Avcı Azmi

**Tetik ve hareket · 380 ms**  
Aynı hedef bonusunda hedef altındaki iz derinleşir. Ses olarak tok tel kullan.

**1** çam yeşili iz → **2** çift çentik → **3** pençe → **4** yarım mühür → **5** avcı arması

### RP13 · Doğa Koruması

**Tetik ve hareket · 320 ms**  
Koruma devreye girdiğinde yapraklar önden kapanır. Ses olarak yaprak sesi kullan.

**1** yeşil yaprak → **2** damar → **3** ikili yaprak → **4** dal → **5** meşe kalkanı

### RP14 · İz Sürücü

**Tetik ve hareket · 360 ms**  
İzleme açılınca görülen hedefin son adımları belirir. Ses olarak çakıl kullan.

**1** bej nokta → **2** ayak izi → **3** ardışık iz → **4** kıvrık patika → **5** parlak son iz

### RP15 · Kritik Odak

**Tetik ve hareket · 420 ms**  
Menzilli kritik oluştuğunda hedefte ince çizgiler kesişir. Ses olarak tiz çın kullan.

**1** altın çizgi → **2** çapraz → **3** köşe çentikleri → **4** daralan kare → **5** elmas odak

### RP16 · Avcı Ritmi

**Tetik ve hareket · 380 ms**  
Atış ritmi bonusunda yayın iki ucunda ışık gidip gelir. Ses olarak ritmik tel kullan.

**1** yeşim uç → **2** karşı uç → **3** akan dalga → **4** çift dalga → **5** nota örgüsü

### RP17 · Keskin Refleks

**Tetik ve hareket · 320 ms**  
Tepki bonusu tetiklenince baş hizasında hava yarılır. Ses olarak kısa puf kullan.

**1** açık gri iz → **2** yatay kesit → **3** hava kıvrımı → **4** çift kıvrım → **5** sönen kanat

### RP18 · Rüzgâr Ruhu

**Tetik ve hareket · 360 ms**  
Rüzgâr bonusunda hedef yolunu ince hava akımı sarar. Ses olarak flüt kullan.

**1** mavi tel → **2** helis → **3** çift helis → **4** dönen tüy → **5** ruh kuşu

### RP19 · Şanslı Avcı

**Tetik ve hareket · 420 ms**  
Ek ganimet gerçekten oluşunca eşyanın üstünden yaprak düşer. Ses olarak para tıkı kullan.

**1** altın benek → **2** filiz → **3** ikili yaprak → **4** yonca → **5** altın çelenk

### RP20 · Kusursuz Av

**Tetik ve hareket · 380 ms**  
Av koşulu tamamlanınca hedef işareti yukarı çözülür. Ses olarak kısa akor kullan.

**1** beyaz halka → **2** kanat → **3** altın çentik → **4** simetrik kanat → **5** avcı madalyası

## Suikastçı · Pasifler

### SP01 · Gölge Bedeni

**Tetik ve hareket · 320 ms**  
Hareket etkisinde gövde izi yarım adım geride kalır. Ses olarak fısıltı kullan.

**1** mor kontur → **2** kırık iz → **3** omuz yankısı → **4** tam iz → **5** duman ikizi

### SP02 · Sessiz Adımlar

**Tetik ve hareket · 360 ms**  
Gizli yürüyüş başlarken ayak halkası içe söner. Ses olarak yumuşak nefes kullan.

**1** füme nokta → **2** topuk izi → **3** sönen dalga → **4** silinen ayak → **5** kapalı kulak

### SP03 · Kritik Ustalığı

**Tetik ve hareket · 420 ms**  
Kritik temasta sivri parçalar çapraz dışa uçar. Ses olarak cam çıtırtısı kullan.

**1** eflatun kırık → **2** iki parça → **3** çapraz → **4** prizma → **5** dağılan elmas

### SP04 · Karanlık İçgüdü

**Tetik ve hareket · 380 ms**  
Tehlike sezildiğinde gölgede göz açılır. Ses olarak alçak nabız kullan.

**1** koyu mor nokta → **2** yarık → **3** göz bebeği → **4** kırpış → **5** üçüncü göz

### SP05 · Vampir Dokunuşu

**Tetik ve hareket · 460 ms**  
Gerçek can kazanımında hedeften göğse kızıl zerre akar. Ses olarak içe çekiş kullan.

**1** kızıl damla → **2** ince kuyruk → **3** iki akış → **4** damar ağı → **5** kalpte kapanan gül

### SP06 · Ölüm Dansı

**Tetik ve hareket · 360 ms**  
Öldürme sonrası hareket bonusunda pelerin kıvrılır. Ses olarak ince zil kullan.

**1** mor etek → **2** şerit → **3** ayak yayı → **4** dönen tül → **5** gölge valsi

### SP07 · Gölge Kopyası

**Tetik ve hareket · 420 ms**  
Kopya etkisi tetiklenince son poz arkada belirip katlanır. Ses olarak yankı kullan.

**1** gri omuz → **2** baş silüeti → **3** tam poz → **4** dalgalı kenar → **5** aynaya kapanış

### SP08 · Gece Avcısı

**Tetik ve hareket · 380 ms**  
Karanlık bonusu açılınca gözler bir kez parlar. Ses olarak gece kuşu kullan.

**1** sarı göz → **2** ikiz göz → **3** kaş izi → **4** ay gölgesi → **5** baykuş yüzü

### SP09 · Hayalet Refleksi

**Tetik ve hareket · 320 ms**  
Savunma tepkisinde beden çizgisi yana kayıp birleşir. Ses olarak ince esinti kullan.

**1** mavi çizgi → **2** kaymış omuz → **3** ters iz → **4** çift kontur → **5** cam silüet

### SP10 · Kaçınma Ustası

**Tetik ve hareket · 360 ms**  
Başarılı kaçınmada eski konumda boş kabuk dağılır. Ses olarak kuru puf kullan.

**1** leylak nokta → **2** ayak izi → **3** boş gövde → **4** duman parçaları → **5** yırtılan tül

### SP11 · Zehir Uzmanı

**Tetik ve hareket · 420 ms**  
Ek zehir yükünde hedefin altındaki damla ikiye ayrılır. Ses olarak cızz kullan.

**1** asit damla → **2** ikiz damla → **3** ince damar → **4** mor kabarcık → **5** zehir çiçeği

### SP12 · Karanlık Enerji

**Tetik ve hareket · 380 ms**  
Kaynak kazanımında gölgeden avuca kıvrım yükselir. Ses olarak bas nefes kullan.

**1** siyah tel → **2** mor uç → **3** ikinci ip → **4** örgü → **5** karanlık inci

### SP13 · Ani Saldırı

**Tetik ve hareket · 320 ms**  
Açılış bonusunda omuz hizasından hedefe ışık sıçrar. Ses olarak çıt kullan.

**1** beyaz çizgi → **2** mor kıvılcım → **3** kesik iz → **4** çatallı uç → **5** anlık yıldız

### SP14 · Ölümcül Ritim

**Tetik ve hareket · 360 ms**  
Ritim eşiğinde hedef yanındaki çizgiler sırayla kapanır. Ses olarak metronom kullan.

**1** bordo tik → **2** iki tik → **3** ritim yayı → **4** üçgen → **5** vurgu mührü

### SP15 · Karanlık Şans

**Tetik ve hareket · 420 ms**  
Şans kontrolü başarıldığında ters dönen pul parlar. Ses olarak para çınlaması kullan.

**1** mor pul → **2** oyma yüz → **3** dönen kenar → **4** çift yüz → **5** tutulma pulu

### SP16 · Seri Kombinasyon

**Tetik ve hareket · 380 ms**  
Zincir yükseldiğinde bilek çevresinde bağ örülür. Ses olarak çift klik kullan.

**1** gümüş düğüm → **2** halka → **3** örgü → **4** zincir → **5** sonsuzluk bağı

### SP17 · Son Nefes

**Tetik ve hareket · 320 ms**  
Kritik can koşulu açılınca ağız hizasından sis çıkar. Ses olarak soluk kullan.

**1** soluk mavi buğu → **2** ince kıvrım → **3** çift akış → **4** uzun iz → **5** kırık ay

### SP18 · Gizli Güç

**Tetik ve hareket · 360 ms**  
Saklı bonus harcandığında göğüsteki dikiş açılır. Ses olarak sürgü kullan.

**1** mor çizgi → **2** küçük yarık → **3** ışık sızıntısı → **4** dört ışın → **5** açılan mühür

### SP19 · Gölge İzi

**Tetik ve hareket · 420 ms**  
Geçerli hareket sonrası zemine kısa ömürlü damga düşer. Ses olarak kum kullan.

**1** füme leke → **2** kesik iz → **3** elmas damga → **4** ardışık desen → **5** kuzgun tüyü

### SP20 · Gölge Efendisi

**Tetik ve hareket · 380 ms**  
Gölge sinerjisi çalışınca kopya çevresinde taç yükselir. Ses olarak boğuk koro kullan.

**1** mor uç → **2** üç diş → **3** yan kıvrım → **4** duman kubbesi → **5** gece tacı

## Büyücü · Pasifler

### MP01 · Mana Yenilenmesi

**Tetik ve hareket · 320 ms**  
Gerçek mana kazanımları birleştirilir, zerreler bele akar. Ses olarak su damlası kullan.

**1** mavi nokta → **2** ince iz → **3** üç boncuk → **4** spiral → **5** mana nilüferi

### MP02 · Ateş Ustalığı

**Tetik ve hareket · 360 ms**  
Ateş etkisinin dış kenarına ek dil oturur. Ses olarak kor sesi kullan.

**1** turuncu uç → **2** kızıl kenar → **3** kor tanesi → **4** dalgalı alev → **5** anka tüyü

### MP03 · Buz Ustalığı

**Tetik ve hareket · 420 ms**  
Soğuk etkisinde temas yerinden kırağı dallanır. Ses olarak ince çatlak kullan.

**1** buz noktası → **2** çatal → **3** dendrit → **4** kristal demeti → **5** kar yıldızı

### MP04 · Fırtına Kalbi

**Tetik ve hareket · 380 ms**  
Elektrik temasında son düğüme kıvılcımlar geri döner. Ses olarak çatırtı kullan.

**1** mavi uç → **2** ikili çatal → **3** dönen yük → **4** elektrik ağı → **5** nabız atan bulut

### MP05 · Zehir Ustalığı

**Tetik ve hareket · 320 ms**  
Zehir yayıldığında geçerli aktarım yolunda sporlar uçar. Ses olarak baloncuk kullan.

**1** yeşil toz → **2** sarı benek → **3** spor ipi → **4** tohumlar → **5** çiçeklenen küf

### MP06 · Ruh Hasadı

**Tetik ve hareket · 360 ms**  
Ruh gerçekten toplandığında simge elde kapanır. Ses olarak koro kullan.

**1** lila tanecik → **2** ince kuyruk → **3** ruh yüzü → **4** çift akış → **5** ruh feneri

### MP07 · Zaman Ustası

**Tetik ve hareket · 420 ms**  
Süre değişiminde yetenek simgesinde ibre döner. Ses olarak tik kullan.

**1** gümüş ibre → **2** çentik → **3** yarım kadran → **4** ters tur → **5** kum saati

### MP08 · Element Ustası

**Tetik ve hareket · 380 ms**  
Element bonusunda kullanılan öğenin mührü döner. Ses olarak akor kullan.

**1** renkli nokta → **2** köşe → **3** üçgen → **4** dört yüz → **5** prizma tacı

### MP09 · Büyü Yankısı

**Tetik ve hareket · 320 ms**  
Gerçek tekrar anında ilk atışın soluk rünü geri açılır. Ses olarak gecikmiş nota kullan.

**1** lavanta yay → **2** ince kopya → **3** çift iz → **4** yansıma → **5** ayna mührü

### MP10 · Sonsuz Enerji

**Tetik ve hareket · 360 ms**  
Bedelsiz kullanımda mana simgesi boşalmadan parlar. Ses olarak tiz zil kullan.

**1** turkuaz çizgi → **2** halka → **3** sekiz bağı → **4** dönen yıldız → **5** sonsuzluk halesi

### MP11 · Büyü Yoğunluğu

**Tetik ve hareket · 420 ms**  
Güç bonusunda büyü çekirdeği kısa süre sıkışır. Ses olarak bas nota kullan.

**1** mor öz → **2** yoğun merkez → **3** iki kabuk → **4** içe akış → **5** yıldız çekirdeği

### MP12 · Mana Kalkanı

**Tetik ve hareket · 380 ms**  
Mana hasar emdiğinde bardan temas yerine ışık uzanır. Ses olarak cam tonu kullan.

**1** mavi çizgi → **2** yay → **3** petek → **4** çatallı hat → **5** su kubbesi

### MP13 · Gizemli Güç

**Tetik ve hareket · 320 ms**  
Özel güç açıldığında avuçta bilinmeyen harfler dizilir. Ses olarak fısıltı kullan.

**1** eflatun harf → **2** çift harf → **3** dönen yazı → **4** şifre halkası → **5** kadim göz

### MP14 · Ruh Bağlantısı

**Tetik ve hareket · 360 ms**  
Bağ kurulunca uçlar arasında nabız ilerler, kopunca söner. Ses olarak tel kullan.

**1** leylak ip → **2** uç boncuk → **3** akan düğüm → **4** örgü → **5** çift ruh mührü

### MP15 · Büyü Tasarrufu

**Tetik ve hareket · 420 ms**  
İndirim uygulandığında harcanmayan pay mana çubuğunda vurgulanır. Ses olarak hafif tik kullan.

**1** açık mavi çizgi → **2** kanca → **3** parlak pay → **4** kesik yay → **5** korunan damla

### MP16 · Aşırı Yükleme

**Tetik ve hareket · 380 ms**  
Yük eşiğinde odak çevresinde enerji taşar. Ses olarak elektrik vızıltısı kullan.

**1** beyaz öz → **2** mor çentik → **3** kaçak kıvılcım → **4** titreşen halka → **5** kırılan dış kabuk

### MP17 · Element Zinciri

**Tetik ve hareket · 320 ms**  
Farklı elementler birleştiğinde renkli düğümler bağlanır. Ses olarak iki nota kullan.

**1** çift benek → **2** bağ → **3** karışım rengi → **4** dönen düğüm → **5** element rozeti

### MP18 · İkinci Şans

**Tetik ve hareket · 1100 ms**  
Dirilme onayında yerdeki parçalar ayaktan başa birleşir. Ses olarak yükselen koro kullan.

**1** altın kıvılcım → **2** beden hattı → **3** onarılan mühür → **4** açılan kanat → **5** yeniden doğuş güneşi

### MP19 · Kadim Bilgelik

**Tetik ve hareket · 420 ms**  
Bilgelik bonusunda baş üstünde sayfa çevrilir. Ses olarak kâğıt kullan.

**1** kehribar sayfa → **2** yazı → **3** katlanan köşe → **4** ışıklı satır → **5** açık kitap

### MP20 · Büyü Hakimiyeti

**Tetik ve hareket · 380 ms**  
Ustalık tetiklenince ellerin üzerinde takımyıldız kapanır. Ses olarak çok sesli çan kullan.

**1** lacivert yıldız → **2** iki nokta → **3** üçgen → **4** dönen harita → **5** göksel taç

## Birleşim sahneleri

- **Kıyamet Yağmuru · M09 + R02 + MP02** — Yalnız kurallar üç etkiyi de doğrularsa çekim halkasını üstteki ateş çemberine bağla. Gerçek inişleri merkeze doğru sırala. Son çarpmada halka içe çöksün, alevler zemindeki çatlaklarda sönsün. Ekipman değiştirildiğinde geçersiz yetenek başlatma.
- **Donmuş Gölge · S01 + MP03** — Ayrılış pozunun kesik dış hattını cam kristalleri doldursun. Kahraman varışta doğrulunca eski poz yukarıdan aşağı ufalansın.
- **Yıldırım Kasırgası · W02 + MP04** — Dönen yayın uçları her gerçek temasta kısa bir elektrik köprüsü kursun. Dönüş bitince kalan yük ayak çevresinde toprağa aksın.
- **Cehennem Yağmuru · R02 + MP02** — Düşüş gölgeleri kehribar renge dönsün. Temaslarda yanan ince halkalar gerçek alan süresince kalsın. Süre yoksa hemen sönsün.

## Luna için teslim kontrolü

1. İlk turda W04, R10, S02, M08 ve WP01, RP11, SP05, MP18'i gerçek zindan içinde kaydet. Hataları düzeltip diğer yetenekleri tamamla.
2. Her kimlik için 1–5 seviyelerini yan yana gösteren bir kare dizisi üret. Aktiflerde hazırlık, çıkış, temas ve toparlanma karelerini, pasiflerde tetik öncesini ve sonrasını göster. Her sınıftan bir örneği efektler açık ve kapalı karşılaştır.
3. Test sahnesinde erişim koşullarını kurarak gerçek oyun olaylarını tetikle. Kilitli, boşa çıkan ve kaynak kazandırmayan örnekleri ayrıca dene. SP05 tam canda, RP19 sıradan düşüşte, MP18 dirilme hakkı yokken oynatılmamalı.
4. REVIEW/ABILITY_ANIMATION_MATRIX.md içinde kimlik, gerçek olay, efekt kaynağı, seviye, test sonucu ve önizleme yolunu kaydet. 40 aktif, 80 pasif ve 600 seviye için eksik kaynakları, kopya görselleri ve çalıştırılmayan testleri bildir. Android çıktısında doğrulamadan mobil onay verme.

