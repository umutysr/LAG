# Hata düzeltmeleri

- **Geçersiz/işgal edilmiş rota adımı eski auto-walk niyetini açık bırakabiliyordu.** Reddedilen hareket adımında otomatik yürüyüş, yaklaşma saldırısı, rota ve hedef temizleniyor; hareket girdisi sıfırlanıp idle güncelleniyor.
- **Alternatif hareket hedefinin ilk A* adımı düşman tarafından işgal edilebiliyordu.** Aday rota ve ilk boş adım doğrulanıyor; düşmanın üzerine gitmek yerine uygun alternatif hücre aranıyor.
- **Toplanabilir eşya, `queue_free()` ertelenene kadar tekrar toplanma isteği alabiliyordu.** `collect_requested` kilidi tek isteği kabul ediyor; envanter doluysa kilit tekrar açılıyor. Toplanan eşya `loot_nodes` listesinden de hemen çıkarılıyor.
- **QA düşman havuzu silinmiş nesneleri `is` tipi kontrolünden önce okuyabiliyordu.** Referans geçerliliği önce kontrol ediliyor.
- **Duvar arkası senaryosunda fixture konumu her zaman erişilebilir LOS-engelli hedef sunmuyordu.** QA kurucusu alternatif geçerli başlangıç konumlarıyla sınırlı tekrar yapıyor. 12. örneğin yeniden koşusu ve son 20 örnek geçti.
- **Dokunma koordinatı/camera hazırlığı bazı tekrarlarda eski ekran dönüşümünü kullanabiliyordu.** QA sarmalayıcısı etkin kamerayı çözüp fixture öncesi/sonrası ekran dönüşümünü yeniliyor.

Üretim oyununun saldırı/kaçış kuralları değişmedi; QA telemetrisi yalnızca Stage 04.6 debug sarmalayıcısında etkin.

- **Sahne kapanışında WAV playback/ObjectDB sızıntısı.** `_exit_tree()` ses çalarlarını durduruyor, stream referanslarını boşaltıyor ve çalar node'larını serbest bırakıyor. `tap_navigation_test.gd --verbose` düzeltmeden önce dört playback ObjectDB + iki WAV resource bildiriyordu; düzeltmeden sonra PASS ile kapandı, leak uyarısı yok.
- **Performans telemetrisi eski CSV'yi seçebiliyordu.** APK içi `user://` altındaki doğru `files/qa_stage046_metrics.csv` yolu doğrudan okunuyor. Ek Android testinde CSV FPS sütunları ve `scene_ready` olayıyla doğrulandı.
