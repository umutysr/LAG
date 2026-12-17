# Aşama 04.2 — Tur sistemi

## Tasarım

Oyun mantığının saati oyuncu komutlarıyla ilerler. Bekleme, tek adım hareket, saldırı, yetenek, iksir, ekipman değişikliği ve ganimet toplama aksiyonları merkezî `LAGTurnManager` üzerinden doğrulanır ve bir kez çözülür. Görsel `_process` akışı, tween'ler, parçacıklar ve ortam animasyonları çalışmayı sürdürür; düşman kararları ve mantıksal etkiler gerçek zamana bağlı değildir.

`LAGActionScheduler` 100 enerji tabanlı deterministik zamanlayıcıdır. Aynı eşiğe ulaşan düşmanlar kararlı kimlik sırasıyla çözülür. Kayıt mantıksal zaman, oyuncu enerjisi, aksiyon numarası ve düşman enerji/hız tablolarını taşır. Durum etkileri ve yetenek beklemeleri tur sayısı olarak tutulur.

Hareket rotası her karo için ayrı oyuncu aksiyonu üretir; her karo sonrasında düşman kuyruğu işlenir. Yeni tehditte, hasarda, yol kapanmasında, yeni komutta veya hedefe varışta otomatik yürüme durur. Düşmana dokunmak bir hedef seçer; menzilde bir saldırı, menzil dışında ise güvenli yaklaşma adımları başlatır. Saldırı tekrar etmek için yeni oyuncu komutu gerekir. Mermi hareketi ve temas animasyonu tamamlanmadan sıradaki aktör çözülmez.

Envanter görüntüleme/inceleme ücretsiz; kuşanma ve çıkarma tur maliyetlidir. Geçersiz, kilitli veya yetersiz manalı yetenek komutu scheduler'a girmez. Kat geçişinde eski aksiyon kuyruğu sıfırlanır.

## Bileşenler

- `game/scripts/core/action_scheduler.gd`
- `game/scripts/core/turn_manager.gd`
- `game/scripts/core/turn_effect_manager.gd`
- `game/scripts/core/combat_controller.gd`
- `game/scripts/main.gd`
- `game/scripts/enemy.gd`
- `game/scripts/core/game_state.gd`
- `game/scripts/core/inventory_screen.gd`
- `game/scripts/core/loot_pickup.gd`
