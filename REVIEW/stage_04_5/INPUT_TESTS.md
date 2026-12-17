# Dokunma ve hedef testleri

- Saldırı/turn çözümü sırasında son dokunuş tek bekleyen komut olarak saklanır; yeni dokunuş eskisini değiştirir.
- Aktif saldırının hedefi/weapon profile'ı bekleyen komuttan ayrıdır. Yeni zemin komutu eski hedef takibini ve yaklaşmasını iptal eder; saldırının temas çözümü mevcut hedefinde tamamlanır.
- Oyuncu turu geri geldiğinde bekleyen düşman veya dünya komutu uygulanır. Menü/HUD dokunuşları `_unhandled_input`'a düşmediğinden dünya emri olmaz.
- Yakın tehdit varken açık oyuncu hareketi ilk kaçış adımını yapabilir; kaçış tur tüketir ve düşman sırası sürer. Otomatik keşif güvenlik kuralı korunur.
- Hedef dokunma toleransı hedefin kendi yarıçapından türetilir (`max(18, target_radius + 8)`), eski 58 px geniş alan kaldırıldı.
