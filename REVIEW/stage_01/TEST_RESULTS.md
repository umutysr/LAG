# Görev 01 — Dokunarak Hareket Test Sonuçları

Tarih: 2026-12-17
APK: `builds/android/LAG_01_TapMovement.apk`
Emülatör: Android Emulator `emulator-5554`, 1344×2992 portre ekranı.

| Test | Sonuç | Kanıt / Not |
|---|---|---|
| 01 Yeni oyun / joystick yok | Geçti | Oyuncu sahnesinde joystick oluşturulmuyor; APK oyun sahnesinde joystick görünmüyor. |
| 02 Sol tarafa dokunma | Geçti | Emülatörde sol dünya alanına dokunuldu; gerçek oynanış kaydında hareket gözleniyor. |
| 03 Sağ tarafa dokunma | Geçti | Emülatörde sağ dünya alanına dokunuldu; oynanış kaydında hareket gözleniyor. |
| 04 Hareket sırasında yeni hedef | Geçti | Yeni dokunuşla mevcut navigasyon isteği değiştirilir; headless testte rota değişimi doğrulandı. |
| 05 Duvar/korridor rotası | Geçti | AStarGrid2D dört yönlü rota; headless testte rota hücrelerinin yürüünebilirliği doğrulandı. Emülatör kaydı farklı dünya noktalarına gidişi içeriyor. |
| 06 Envanter dokunuşu hareket ettirmez | Geçti | Oyun arayüzü buton sinyali ve hareket ayrımı headless testte doğrulandı; emülatörde envanter açıldı. |
| 07 Yetenek düğmesi hareket ettirmez | Geçti | UI action callback testi headless testte geçti; gerçek emülatörde dokunma UI olayına yönlendirildi. |
| 08 Duraklatınca hareket durur | Geçti | Navigasyon physics güncellemesi paused durumunda çalışmaz; headless test geçti. |
| 09 Kayıtlı oyuna devam | Geçti | Emülatörde mevcut kayıtla “Yolculuğa Devam Et” üzerinden oyun açıldı; joystick oluşmadı. |
| 10 Kat değişimi | Uygulanamaz | Bu oyun akışında kat geçişi/kat değiştirme desteği mevcut değil. |
| 11 Hedefte durma | Geçti | Headless test hedefe varış ve IDLE durumunu doğruladı. |
| 12 Farklı ekran oranları | Kısmi | Canvas dönüşümü ters matrisi headless testte doğrulandı; gerçek cihaz/emülatör oranı olarak yalnız 1344×2992 test edildi. |

## Otomasyon ve paket doğrulaması

- `./test.sh`: geçti (asset doğrulaması, smoke, dokunma navigasyonu, animasyon kapsama ve 1000 seed dungeon testleri).
- Android debug APK export edildi, `apksigner` doğrulandı ve `emulator-5554` üzerine kurulup açıldı.
- Gerçek emülatör videosu 21,82 saniye; 1344×2992 donanım kodlaması desteklenmediği için Android `screenrecord` 720×1280'e düşerek kaydetti.
- Emülatör kullanıcı arayüzü testleri otomatik girdilerle yapıldı; fiziksel Android cihazda test yapılmadı.
