# Aşama 2 — Test Sonuçları

Tarih: 2026-12-17

## Geçti

- `./test.sh`: animasyon kaynak doğrulaması, temel oynanış duman testi, Aşama 1 dokunarak gezinme testi, animasyon çalışma zamanı kapsamı, 1000 seed dungeon testi ve kalıcı nüfus testi geçti.
- Birinci kat: seed başına 15 sabit düşman kaydı; başlangıç odası güvenli; düşman kimlikleri tekil ve konumlar yürünebilir.
- Beş düşman öldürüldükten sonra 60 saniyelik simülasyon, kayıt/yükleme ve oda dönüşü: nüfus 10 kaldı; ölü kayıtlar geri gelmedi.
- Hasar almış düşman canı kayıt/yüklemede korundu.
- Aynı seed aynı oda/koridor/düşman yerleşimini üretti; farklı seed başka harita üretti.
- 1000 seed üzerinde birinci kat nüfusu, başlangıç mesafesi, güvenli başlangıç, merdiven erişilebilirliği ve düşman konumu kontrolleri geçti.
- 30 katın mantıksal düşman bütçeleri üretildi; boss içeriği olmayan katlarda geçiş kilidinin kapalı kaldığı doğrulandı.
- Dokunarak hareket testleri tekrar geçti; joystick bulunmuyor.
- Android debug APK dışa aktarıldı, ZIP bütünlüğü doğrulandı, `emulator-5554` üzerine kuruldu ve çalıştırıldı. Emülatörde birinci kat görüntüsü `gameplay.png` olarak yakalandı.

## Kapsam sınırları ve başarısız/uygulanamayan doğrulamalar

- Gerçek oynanışla merdivene gidip kat değiştirme videosu üretilemedi; `floor_transition.mp4` teslimat dışı bırakıldı. Kat geçişi mantığı otomatik testte bir kat artırımı, can/mana korunması ve boss kilidi üzerinden doğrulandı.
- Gerçek boss uygulaması projede bulunmadığından 5., 10., 15., 20., 25. ve 30. kat boss kilitleri dürüstçe kapalı. Bu nedenle 30 katlık uçtan uca oynanış ve boss yenerek ilerleme tamamlanmış değildir.
- 60 saniye kontrolü insan oynanışı değil, otomatik test içindeki simülasyondur.
- 1000 seed kontrolü kat üretim mantığını sınar; her katın gerçek oynanış oturumu değildir.
- Emülatör açılışı ve görüntü alımı doğrulandı; fiziksel Android cihaz testi yapılmadı.
- Emülatör `dumpsys meminfo` örneğinde süreç PSS toplamı yaklaşık 178 MB ölçüldü. FPS/frame-time ölçümü yapılmadı.
- Headless Godot testlerinin kapanışında ObjectDB/RID kaynak temizleme uyarıları görüldü; test sonuç kodları sıfır ve kontroller başarılıydı.

## APK

`builds/android/LAG_02_PersistentDungeon.apk` — Android debug imzalı, yerel makinede.
