# Hero görsel durum geçişleri

`IDLE → MOVING` yalnız geçerli grid adımında; tween bitişinde vektör sıfırlanınca `IDLE`.
`IDLE/MOVING → ATTACKING` yalnız yönlü klip doğrulanıp aksiyon başladığında; aksiyon kilidi klip boyunca locomotion yazımını engeller. Temas bir defa çözülür, klip/mermi tamamlandığında kilit açılıp `IDLE` veya sonraki komut uygulanır.
`→ CASTING` yetenek animasyonu süresince locomotion kilitlidir.
`→ HIT_REACTION` tepki süresi/klip bitene kadar kilitlidir.
`→ DYING → DEAD` ölüm akışı ana oyun mantığında kalır; bu aşamada permadeath/ölüm tasarımı değiştirilmedi.

Yönlü atak klipleri için otomatik smoke testi 6 profil × 8 yönü kontrol eder. Android'de bu aşamada gerçek dokunma ile doğrudan gözlenen yönler doğu ve güneydoğudur; sekiz yönün tümü emülatörde tek tek denenmiş değildir.

`eight_direction_combat.mp4` yalnız Android'de alınan doğu ve güneydoğu örnek kliplerini birleştirir; başlığın aksine bütün sekiz yönü kapsadığı iddia edilmemektedir.
