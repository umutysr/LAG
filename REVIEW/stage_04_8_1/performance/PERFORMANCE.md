# Stage 04.8.1 — Godot Android performans ölçümü

Gerçek Android emülatöründe üretim ana sahnesini kullanan izole deterministic QA oyunuyla kesintisiz 10 dakikalık koşu. Ölçüm Godot render döngüsünden `Engine.get_frames_per_second()` ve her `_process` çağrısı arasındaki `Time.get_ticks_usec()` farkıyla alınmıştır. QA sahnesinde `Engine.time_scale = 2.0` olduğundan FPS örnekleri yaklaşık her 0,5 gerçek saniyede alınır; kare aralıkları ise monotonik duvar saatiyle ölçülür. QA koşusu 60 saniye dokunmasız görüntü, ardından gerçek Android dokunuşlarıyla hareket ve saldırı içerir.

- Ölçülen pencere: 599.567 saniye
- Godot FPS ortalaması: 59.859 (1162 FPS örneği)
- P1 düşük FPS: 58.0
- En düşük gözlenen FPS: 50.0
- Kare süresi ortalaması: 16.7061 ms
- Kare süresi p95: 17.857 ms
- Kare süresi p99: 19.3561 ms
- En uzun kare: 113.829 ms
- Kare süresi örnekleri: 35916

Ham dosyalar: `GODOT_RUNTIME_METRICS.csv`, `GODOT_FRAME_TIMES.csv`; özet `PERFORMANCE_SUMMARY.csv`. Oturum boyunca ekran kaydı segmentleri alındı; p95/p99 bu emülatör kayıt koşulunu da kapsar.
