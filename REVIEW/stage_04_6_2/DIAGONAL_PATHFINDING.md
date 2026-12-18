# Diagonal pathfinding

`game/scripts/dungeon_floor.gd` navigasyon ızgarası artık 8 komşu kullanır. Chebyshev ölçüsü `max(abs(dx), abs(dy))` açık alandaki minimum hareket turunu verir. `AStarGrid2D.HEURISTIC_CHEBYSHEV` bu rota maliyet kestirimi için seçilmiştir.

Köşeden geçiş `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES` ile engellenir. Solid noktalar duvarları temsil eder; başlangıç ve hedef de açık olmalı. Yol noktaları `cell_to_world_center()` ile dönüştürülür. Trap weight'leri korunur; A* tehlikeli karolara ağırlık vererek mevcut tuzak kaçınmasını sürdürür.

Her yol noktası oyuncu tarafında tek `_perform_navigation_step()` çağrısıyla çözülür. Böylece çapraz hareket tween'i daha uzun sürse de tur maliyeti bir adımdır. Düşman hareketi aynı A* yolunu ve karo merkezi dönüşümünü kullanır. Yakın saldırı menzili mevcut hedef yarıçapını da kapsadığı için çapraz bitişik merkezler yakın dövüş menzilinde kalır; menzilli saldırı LOS ve gerçek dünya menzili kontrolünü korur.

Doğrulanmış açık koridor örneği: `(5,5)` → `(10,10)`, beş çapraz komşu, beş hareket. Engel testi çapraz ilk adımın iki bloklu yan karodan geçmediğini doğrular. `TILE_CENTER_TESTS.csv` ve headless test komutu: `godot --headless --path game --script res://tests/stage_04_6_2_grid_test.gd`.
