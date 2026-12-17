# 04.5 — Kök neden

- Mavi yarı saydam yelpaze `attack_trail.gd` içindeki `draw_colored_polygon()` / `draw_arc()` çiziminden geliyordu. `main.gd` her yakın saldırıda bu düğümü gösteriyordu; efekt silahın hareketinden bağımsızdı.
- `main.gd` saldırı sırasında da genel animasyon güncellemesini çağırıyor, yaklaşma rotası ve hareket vektörü her durumda temizlenmiyordu. Animasyon kontrolcüsü aksiyon klibi kilidi uygulamadığından locomotion güncellemesi saldırı klibini ezebiliyordu.
- Saldırıya dokunma sırasında `turn_manager.is_waiting()` false ise dünya dokunuşu atılıyordu. Bu, saldırı/animasyon çözülürken kaçış veya hedef değiştirme komutunu kaybettiriyordu.
- Yakındaki tehdit kontrolü kasıtlı oyuncu hareketini de kestiği için düşman yanından kaçış başlayamıyordu.
- Hedef seçicide sabit 58 px tolerans düşman sprite sınırını aşıyor, boş zemini hedef dokunuşu sayabiliyordu.
- Android QA emülatöründe gerçek dokunmada `unarmed_attack_1_e` ve `unarmed_attack_1_se` klipleri, hareket sırasında `walk_*` klipleri ve saldırı sonrasında idle durumları loglandı. Eski efektli Stage 03 kaydı ile güncel kayıtta fark görsel olarak incelendi.
