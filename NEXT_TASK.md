# Sonraki çalıştırılabilir görev

1. Aşama 04 Android test sahnesinin beyaz ekran root cause'unu düzelt; normal save verisini koru ve test harness olmadan production APK'yı değişiklikten sonra tekrar başlat.
2. Unarmed, yay ve asa testlerini gerçek emulator touch olaylarıyla kaydet; fiziksel cihaz yoksa bunu açıkça belirt.
3. Saldırı/hit/death animasyonlarına 8 yönlü authored pose variantları üret; test raporundaki eksikleri kapat.
4. Animasyon olaylarını görsel temasla Android slow-motion capture'da doğrula, GIF/video önizlemelerini yenile.
5. Ekipman attachment art layer'larını mevcut hero clip'lerine bağla ve her animasyon yönünde clipping kontrolü yap.
6. `./test.sh`, APK imza ve emulator launch regression testlerini çalıştır.
