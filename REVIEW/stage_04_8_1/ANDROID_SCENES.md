# Stage 04.8.1 — Android sahne görüntüleri

Görüntüler `emulator-5556` üzerinde, 900×1600 dikey Android emülatöründe çalışan Godot oyunundan `adb exec-out screencap` ile alındı. QA yardımcı paneli gizlenmiştir; oyun içi HUD ve sahne öğeleri görünür.

| Sahne | Görsel |
|---|---|
| Küçük oda | `small_room_android.png` |
| Normal oda | `normal_room_android.png` |
| Büyük oda | `large_room_android.png` |
| Dar koridor | `narrow_corridor_android.png` |
| Geniş koridor | `wide_corridor_android.png` |
| Düşmanlı oda | `enemy_room_android.png` |
| Eşyalı oda | `item_room_android.png` |
| Merdivenli oda | `stairs_room_android.png` |

Sekiz görüntünün montajı `SCENE_COMPARISON.png` içinde bulunur. Kamera karşılaştırması aynı normal oda, seed ve karakterle `same_scene_9_columns.png`, `same_scene_10_columns.png` ve `same_scene_11_columns.png` dosyalarını kullanır. Kamera değeri ile zoom oranları `ZOOM_SCENE_METADATA.csv` dosyasındadır; montaj `ZOOM_COMPARISON.png`.

Sahne koordinatları `ANDROID_SCENE_FIXTURES.json` içinde tutulur. Üç zoom değerinde kamera yatay görünümü sırasıyla 9, 10 ve 11 karoya ayarlandı.
