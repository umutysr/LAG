# Animasyon kapsamı

`hero_animation_controller.gd` 8 yönün her biri için ayrı klip kurar. Yürüyüş/koşu ve boşta bekleme mevcut v3 yönlü dizilerini kullanır. Stage 04.3 tarafından yeniden üretilen 12 karelik klipler: üç silahsız kombinasyon, kılıç, ağır silah, hançer, yay, asa, büyü, darbe tepkisi ve ölüm. Çalışma zamanı kaynağı Android APK içinde `ResourceLoader` üzerinden yüklenir.

| Klip | Yön | Kare/yön | Test |
|---|---:|---:|---|
| Idle / walk / run | 8 | 12 | sprite frame ve klip kapsam testi |
| Silahsız 1/2/3 | 8 | 12 | poz çeşitliliği + v3 olay klibi |
| Kılıç / ağır / hançer | 8 | 12 | poz çeşitliliği + silah profili seçimi |
| Yay / asa / büyü | 8 | 12 | bırakış karesi ve yönlü seçim |
| Hasar / ölüm | 8 | 12 | yön seçimi |

Otomatik test 600 yetenek seviyesi için mevcut animasyon olay/motif bağlarını da doğrular: 40×5 aktif ve 80×5 pasif seviye. Bu test, 600 seviyenin her biri için farklı tam-vücut hareket klibi üretildiği anlamına gelmez; mevcut kimlik, seviye ve motif kaynaklarını koruduğunu doğrular.

Önizlemeler `animations/` altında. Üretim cihazında kare kare gözlem gerektiren bölümler ve kalan sanat kusurları `TEST_RESULTS.md` ve `BEFORE_AFTER.md` içinde belirtilmiştir.
