# Düzeltilen hatalar

1. Bekleyen dünya dokunuşu `world` türü genel komut olarak saklanıp yeni konumda düşman bulursa saldırıya dönüşebiliyordu. Komut artık niyete göre `move` veya `attack` olarak kaydedilir; hareket çözümü yalnızca hareket/etkileşimi işler.
2. Hareket hedefi sonraki turda düşman tarafından işgal edilirse hedefi saldırı olarak yorumlamak yerine güvenli, erişilebilir boş hücre aranır; uygun hücre yoksa rota iptal edilir.
3. Önceden görünür yakındaki düşman, oyuncunun hedefli yaklaşmasını tamamen kesiyordu. Bilinçli saldırı yaklaşması ile güvenli keşif yürüyüşü ayrıldı; ilkinde rota menzile kadar sürer, keşifte tehlike yaklaşınca durur.
4. QA'da bütün yönleri eşit aralıklı koordinatlarla basmak, daraltılmış Android UI sırasındaki gerçek yön butonlarıyla uyuşmuyordu. Test düğmeleri gerçek ekran merkezlerinden kalibre edildi.
5. Android `screencap` geçici bozuk PNG döndürebiliyordu. Yakalama artık sınırlı yeniden deneme yapıyor.
6. Sahne kapanışında AudioStreamPlayer WAV akış referansları kalabiliyordu. Ana sahne çıkışında çalma durdurulup stream referansları bırakılıyor.
7. Idle 15 FPS'te yaklaşık 0,8 saniyede dönüyor ve eski karelerde kol/pelerin salınımı gereğinden fazlaydı. Nötr hero_v3 pozundan sekiz yön için yeni 12 karelik, 2,4 FPS (5 saniye) klip üretildi. Siluet, ayaklar, gövde kökü, kollar ve silah geometrisi sabit; yalnız göğüs/örtü tonlaması ve göz ışığı kontrollü birkaç piksel değeriyle değişiyor.
8. QA idle doğrulaması artık yön kontrolüne basınca gerçek hero facing değerini ayarlıyor ve QA hız çarpanını 1× yapıyor. Böylece Android'de her idle yönü tur harcamadan gözlemlenebiliyor.
9. Android idle otomasyon komutu pytest'in `*_test.py` keşif kalıbına uyduğu için test koleksiyonunda yanlışlıkla çalıştı. Çalıştırılabilir yardımcı `run_android_idle_qa.py` olarak adlandırıldı; uygulama başlatma/telemetri beklemesi ve dokunma sonrası log beklemesi eklendi. Son pytest çalıştırması 2/2 geçti.
