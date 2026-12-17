# Performans ölçümü

Ölçümler 720×1600 boyutlu API 37 ARM64 AVD'den alınmıştır; fiziksel cihaz sonucu değildir. GPU frame-time Godot/SurfaceView için ölçülebilir şekilde sunulmadığından raporlanamıyor. Gösterilen process time CPU frame process ölçümüdür, GPU süresi değildir.

| Durum | Renderer | Gözlem |
|---|---|---|
| Önceki otomatik AVD | ANGLE/SwiftShader | Önceki QA kaydı yaklaşık 1 FPS; yazılım render yolu |
| Güncel host AVD, soğuk açılış sonrası ilk ölçüm | M2 Max host GPU / GLES | 58–60 FPS; CPU process yaklaşık 6.8–10.3 ms; draw calls 72; texture belleği yaklaşık 141 MiB |
| Güncel QA, etkileşim ve lifecycle yükü | M2 Max host GPU / GLES | Değişken yaklaşık 28–46 FPS; CPU process sıçramaları yaklaşık 30–175 ms; draw calls 72; render objects yaklaşık 435; texture belleği yaklaşık 141.5 MiB |

Eski yazılım sonucu ile host sonucu yalnızca kod değişikliği karşılaştırması değildir; renderer yolu da değişmiştir. Soğuk başlangıcın ilk saniyeleri ve emülatör CPU yükü kararlı oyun ölçümünden ayrıdır. Bu yüzden 60 FPS hedefinin genel olarak sağlandığı iddia edilmiyor. Yoğun QA oturumunda en az 30 FPS hedefi de her örnekte korunmadı.

CPU darboğazları azaltmak için ışık titreşim, tuzak/işaret çizimi, HUD güncellemesi, dünya redraw ve keşif sorguları seyrekleştirildi; idle süreçleri kapatıldı ve kahraman klip atlasları paylaşımlı yüklendi. Sanat kareleri azaltılmadı. AVD emülatör CPU yükü ve QA sahnesi ölçümleri etkiledi.
