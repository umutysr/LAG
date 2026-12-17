# Android test sonuçları

Test platformu: M2 Max üzerindeki Android API 37 ARM64 host-GPU emülatörü. Fiziksel Android cihazda test yapılmadı. QA sahnesi gerçek `main.tscn` oyun sahnesini kullanır; QA kontrolleri yalnızca test build'indedir.

| Senaryo | Sonuç |
|---|---|
| Gerçek oyun sahnesinin açılması ve render | Geçti; soğuk açılış ilk yüklemesi 10–16 sn sürebildi |
| Ekranda hero/enemy görünmesi | Geçti; `android_runtime_qa.png` |
| QA dokunuşlarıyla silah modlarının dolaşılması | Kayıt alındı (`android_combat_host.mp4`); her silah için hasar ve animasyon doğruluğu ayrı ayrı ölçülmedi |
| 20 sahne oluştur/kapat döngüsü | Geçti; `memory_cycles_android.csv`; monoton bellek artışı gözlenmedi |
| 30 sn emülatör ekran kaydı | Oluşturuldu; 29.55 sn, ortalama yaklaşık 18.3 FPS, akıcı performans hedefini karşılamıyor |
| 60 sn idle, background/resume ve save/load | Bu aşamada otomatik ve tekrarlanabilir Android senaryosu olarak tamamlanmadı |
| Sekiz yön saldırı, maksimum menzil, duvar arkası, hasar/ölüm, çift dokunma | Android emülatöründe tümü ayrı ayrı doğrulanmadı |
| Fiziksel cihaz QA | Yapılmadı |

APK'daki görüntü/işlem hata kayıtlarında fatal exception, script parse hatası veya OOM bulunmadı. Eksik senaryolar geçer olarak işaretlenmemiştir.
