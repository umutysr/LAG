# Karakter QA

- Hero v3 görünümü değiştirilmeden yeni yönlü ölüm klibi üretildi ve runtime ölüm sprite'ları yeniden işlendi.
- Ölüm klibi 8 yön × 12 kare; çökme, dizlerin çözülmesi, yere iniş ve son yatay poz evreleri içerir. `previews/characters/stage_04_3/death_8way.png` güncellenmiştir.
- Hero klipleri 8 yönlü 96×96 karelerden paylaşımlı runtime atlaslarına paketlendi; atlas yoksa mevcut kare dosyalarına geri dönüş korunur.
- Gerçek runtime screenshot: `android_runtime_qa.png`; 20 sahne yaşam döngüsü sonrası: `lifecycle_progress.png`.
- Ölüm klibinin sekiz yönlü gerçek Android dokunmatik senaryosu bu aşamada uçtan uca doğrulanmadı. Ölüm hareketinin kare kare anatomik değerlendirmesi Android üzerinde tamamlanmış sayılmıyor.
- 200 ekipman katmanı bu aşamanın kapsamı dışındadır; bağlantı altyapısı bu raporla tamamlanmış kabul edilmez.
