# Stage 04.6.2 — Eight direction movement

## Uygulama

- `AStarGrid2D` diagonal komşulukla kurulur; Chebyshev heuristic kullanılır.
- `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES`, çapraz geçişte iki yan karonun da açık olmasını zorunlu tutar. Duvar köşeleri kesilmez.
- Her A* waypoint'i bir bitişik karo merkezidir. Düz ve çapraz waypoint aynı tek oyuncu hareket eylemini tüketir.
- Karakter waypoint'e doğrusal tween ile gider; süre mesafeye göre `distance / 128 px/s` hesaplanır. Tur sayısı geometrik tween mesafesinden etkilenmez.
- Hedef karo konumu dokunma noktasından ayrıştırılır ve tek `cell_to_world_center` fonksiyonuyla merkezlenir. Aynı karo komutu hareketsiz ve tur harcamadan tamamlanır. Kapalı/hedeflenemeyen karo reddedilir.
- Klavye adımları eşzamanlı basılı yön tuşlarından çapraz vektör oluşturur. Sekiz yönlü dokunmatik rota A* üzerinden hesaplanır.
- Düşmanların kayıtlı konumları yüklenirken karo merkezine oturtulur. Düşman adım sınırı çapraz komşu merkezini kapsar.

## Doğrulama

`game/tests/stage_04_6_2_grid_test.gd` Godot headless testinde sekiz yönün her biri 3 komşu adımda tamamlandı. Engel olmayan (5,5) → (10,10) örneği 5 waypoint/5 tur üretti; aynı karoya rota boş döndü. Köşe engeli senaryosunda çapraz kesme doğrulanmadı.

`TILE_CENTER_TESTS.csv` testinde ilk odadaki 100 yürünebilir karo için 9 iç nokta (köşelere yakın, kenarlara yakın ve merkez) ayrı ayrı eşlendi: 900/900 sonuç aynı karonun merkez koordinatı, hata 0 px. Bu 900 örnek motor koordinat testidir; AVD üzerinde 900 fiziksel adb dokunuşu değildir.

## Gerçek Android kapsamı

Pixel 10 Pro AVD (Android 37, 1280×2856) üzerinde debug APK kuruldu ve açıldı. Gerçek adb dokunma sırası ile `eight_direction_movement.mp4` ve çapraz rota ile `diagonal_movement.mp4` kaydedildi. Her yönün üç karo adımı, yönlü saldırı/kaçış ve duvar köşesi gerçek AVD üzerinden ayrı ayrı ölçülmedi; emülatördeki 900 dokunma da çalıştırılmadı. Ayrıntı: `ANDROID_TEST_RESULTS.md`.
