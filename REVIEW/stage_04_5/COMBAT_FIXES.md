# Savaş düzeltmeleri

- Eski saldırı yelpazesi scripti ve runtime bağlantısı silindi. Normal vuruşta yalnızca kısa, küçük temas izi/partikül kaldı; büyük mavi geometri yok.
- Ağır silah vuruşunda küçük toz/taş vurgusu ve sınırlı sarsıntı profili korunuyor. Ok/asa mermileri yakın dövüş izi kullanmıyor.
- Temas çözümü idempotent fonksiyona alındı. Klip normal biterse temas önce çözülür; bekçi süresi dolarsa da saldırı teması atlanmadan aksiyon kapatılır. Mermi varsa mermi tamamlanana kadar aksiyon bekler.
- Saldırı başlangıcında eski rota/otomatik yaklaşma iptal edilir, `move_dir` sıfırlanır, hedefe dönülür ve yönlü klibin varlığı doğrulanır.
- Animasyon kontrolcüsündeki `action_locked`, saldırı/hasar klibi boyunca walk/run değişimini engeller.
- Animasyon eksik/boşsa saldırı aksiyonu kabul edilmez.
