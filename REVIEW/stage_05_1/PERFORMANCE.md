# Performans ölçümü

Ölçüm kaynağı: gerçek Android emülatöründeki Stage 05 QA HUD ve `adb shell dumpsys gfxinfo` örneği. QA HUD örneği yaklaşık 655 draw call, 163 MiB texture belleği ve 66.9 ms process/frame süresi gösterdi. Gfxinfo örneğinde 50. yüzdelik 16 ms, 90. yüzdelik 65 ms, 95/99. yüzdelikler 500 ms idi; başlangıç/jank kareleri de örneğe dahildir.

Örnekler kararlı 60 FPS'i göstermiyor. Tek emülatör karesi/örneği 10 dakikalık performans koşusu yerine geçmez; bu nedenle 10 dakika testi tamamlandı olarak işaretlenmedi. Gölge haritaları azaltıldı, ancak daha geniş CPU/render profili ve boş alan/harita çizim sorunu çözülmeden performans hedefi karşılanmış sayılamaz.
