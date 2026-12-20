# Android Performans Ölçümü

- Cihaz: Android Emulator, 720×1600 dikey, Apple M2 Max host GPU.
- Renderer: Google / Apple, Android Emulator OpenGL ES Translator, OpenGL ES 3.0 (Metal 4.1).
- Kaynak: Godot `Engine.get_frames_per_second()` ve her karede `Time.get_ticks_usec()` farkı; 60 saniyelik uygulama telemetrisi `frame_times_android.csv` içinde. Render sayaçları Godot `Performance` monitorlarından alındı.
- Aynı QA ana sahnesinde 60 saniyelik kayıtsız performans penceresi; ayrıca 16 gerçek Android dokunuşunu içeren 60,008 saniyelik ekran videosu üretildi.

| Ölçüm | Sonuç |
|---|---:|
| Ortalama FPS (kare sürelerinden) | 60,39 |
| FPS P1 (düşük uç) | 50,33 |
| Kare süresi P95 | 18,76 ms |
| Kare süresi P99 | 19,87 ms |
| En uzun ölçülen kare | 43,55 ms |
| Ortalama script process süresi | 5,19 ms |
| Ortalama draw call | 79 |
| Render object | 764 |
| Doku belleği | 102,78 MiB |
| Statik bellek | 53,02 MiB |

Ortalama hız 60 FPS hedefinde. P95/P99 16,67 ms sınırının biraz üzerinde olduğundan her karede 60 FPS garantisi verilmemiştir. Önceki yaklaşık 66,9 ms gözlemi bu ölçümde tekrarlanmadı.
