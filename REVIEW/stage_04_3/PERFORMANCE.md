# Stage 04.3 performans ölçümü

Ölçüm Android 17 API 36, `sdk_gphone64_arm64` emülatöründe; OpenGL ES 3.1 ANGLE/SwiftShader yazılım render'ı ile yapıldı. Bu sonuç fiziksel Android cihaz performansı olarak genellenemez.

| Ölçüm | Gözlenen değer |
|---|---:|
| QA ekranındaki `Engine.get_frames_per_second()` | yaklaşık 1 FPS |
| Android `screenrecord` akışı | yaklaşık 0,67 FPS |
| `dumpsys meminfo` toplam PSS | 172,171 KiB (yaklaşık 168 MiB) |
| Native heap | 98,412 KiB (yaklaşık 96 MiB) |
| RSS | 303,820 KiB (yaklaşık 297 MiB) |
| QA ekranındaki Godot statik bellek monitörü | 61–62 MiB |
| Anlık `top` CPU örneği | yaklaşık %70 |

FPS kabul hedefi karşılanmadı. Yazılım GPU ve 1344×2992 emülatör hedef yüzeyi ölçümü sınırlıyor; yine de bu darboğazı kanıtlamadan cihaz performansı iyi sayılamaz. Render maliyeti bu görevde azaltılmadı; mevcut dungeon, ışık/fog görünümü korunurken gerçek Android GPU'lu fiziksel cihazda profiler ölçümü gerekir.

Önceki ObjectDB/resource uyarılarında testlerin audio playback'leri durdurup hemen çıkması nedeniyle mixer referansları kapanmadan test sürecinin sonlandığı görüldü. Animasyon kapsam testine 0,5 sn ses kuyruğu temizleme eklendi ve verbose tekrarında bu testte sızıntı uyarısı kalmadı. Smoke ve turn testlerinin eski tam paket koşusunda kalan benzer uyarıları ayrıca not edilmiştir; final regression sonuçları `TEST_RESULTS.md` içindedir.
