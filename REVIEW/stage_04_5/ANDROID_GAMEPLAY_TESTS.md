# Android oynanış QA

Test cihazı: Android API 37 ARM64 emülatörü, Apple Silicon M2 Max üzerinde host GPU. Fiziksel Android cihaz değildir.

Gerçek Android dokunuşları ve runtime logları:

- Silahsız düşmana dokunuş: `unarmed_attack_1_e`, `move=(0,0)`, `navigation.active=false`, hedef `F01_E001`; aksiyon bitince idle.
- Saldırı sırasında boş zemine dokunuş: bekleyen komut tek slotta tutuldu; attack klibi tamamlandıktan sonra logda `walk_n` / `walk_w`, yeni hedef boş ve navigation aktif görüldü. Oyuncu eski hedefe kilitli kalmadı.
- İkinci düşmana dokunuş: `pending=enemy` ardından hedef `F01_E002` ve `unarmed_attack_1_se` kaydedildi.
- Yay test butonuyla kuşanma: QA overlay “Kuşanıldı: YAY · Hedef uzaklığı 128 px” gösterdi; düşman dokunuşunda `bow_attack_e` oynadı ve ardından idle oldu. Mermi temas/duvar test matrisi bu aşamada kapsamlı biçimde tekrar edilmedi.
- Görsel saldırı ekranı `/tmp/qa_tap_enemy.png` olarak gerçek emülatör screencap'ten alındı; eski Stage 03 video karesiyle `before_after.png` içinde karşılaştırıldı. Güncel yakın saldırıda mavi dolu alan görünmüyor.

Sınırlamalar: 50 geçiş, 12 senaryonun tamamı ve bütün sekiz yön Android'de uzun manuel tekrar olarak yürütülmedi. Derleme/otomatik regresyon bunların yerine sayılmıyor. QA emülatör FPS'i değişken (yaklaşık 14–45 arası gözlendi); fiziksel cihaz sonucu değildir. `ranged_combat.mp4` yay kuşanma ve gerçek okçu klibini gösterir.
