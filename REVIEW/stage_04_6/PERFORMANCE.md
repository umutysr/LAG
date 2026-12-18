# Stage 04.6 — Performans

Ölçüm: ARM64 Android emülatörü, Apple M2 Max GPU host üzerinden OpenGL ES 3.0 / Metal çevirisi. 600 saniyelik QA otomasyon koşusu, 1152 örnek.

| Ölçüm | Sonuç |
|---|---:|
| Ortalama FPS | 59,18 |
| En düşük FPS örneği | 1 FPS |
| P1 düşük FPS | 28 FPS |
| Ortalama Godot process süresi | 13,361 ms |
| Ortalama fizik süresi | 0,586 ms |
| Ortalama çizim çağrısı | 93,069 |
| Ortalama render nesnesi | 508,066 |
| Texture belleği | 141,33 MiB |
| Godot statik bellek ort./maks. | 54,973 / 55,024 MiB |

GPU frame time bu emülatör profilinde ayrı ölçülemedi. Min FPS tekil değer; kaydı inceleme videosunda oyun genel olarak 60 FPS overlay gösterdi, fakat düşük uç değerler nedeniyle 60 FPS hedefi her kare için doğrulanmış değil. 10 dakikalık ölçüm önceki QA koduyla alındı; son kaynak değişikliği yalnızca idle görsel klipleri ve QA kontrolüdür. Final production APK ayrıca 35 saniye çalıştırıldı.

20 sahne aç/kapat döngüsü tamamlandı. Yeni çevresel efektler bu aşamada eklenmedi.
