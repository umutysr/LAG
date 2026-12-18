# Stage 04.6 — Görsel inceleme

- Önceki idle kaynağı 15 FPS'ti ve 12 karelik döngüyü 0,8 saniyede tamamlıyordu. Kaynak pozlar kolları öne çekip pelerini belirgin biçimde savuruyordu.
- Yeni idle, nötr hero_v3 karelerinden üretildi: 12 kare / 2,4 FPS = 5 saniye. Gövde, kollar, siluet, alfa sınırı, ayak/zemin satırları ve dünya kökü değişmiyor. Göğüs ve pelerin uçlarında yalnızca en fazla iki renk seviyesi, gözlerde en fazla dört seviye değişimi var.
- Android'de gerçek `idle_n`, `idle_ne`, `idle_e`, `idle_se`, `idle_s`, `idle_sw`, `idle_w`, `idle_nw` klipleri hem silahsız hem kılıç kuşanmış durumda açıldı. 16/16 PASS; her seçimde tur sayacı 0 kaldı.
- Gerçek production APK'da 35 saniye boyunca giriş gönderilmedi. Başlangıç/son ekran görüntülerinde kahraman ve düşman yerleri sabit, can değeri değişmiyor. Video: `production_idle.mp4`; kıyas: `idle_runtime_before_after.png`.
- Sprite karşılaştırması: `idle_before_after.png`; Android yön/donanım görüntüleri: `idle_android_contact_sheet.png`.
- Karakterin görsel kimliği değiştirilmedi. QA görüntüleri yalnızca otomasyon paketi ve debug test sahnesindendir.
