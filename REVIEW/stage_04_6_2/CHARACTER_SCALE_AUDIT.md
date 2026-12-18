# Hero V3 scale ve ayak hizası denetimi

## Kaynak ve sabitler

`hero_animation_controller.gd` bütün atlas karelerini 96×96 `AtlasTexture` region'larından kuruyor. Oyuncu sahnesinde tek `AnimatedSprite2D` kullanılıyor; ölçek idle/walk/run/action boyunca `Vector2(1.1, 1.1)`. `centered = false`; sprite ve ekipman aynı `HERO_VISUAL_PROFILE.ROOT_OFFSET` ile FeetAnchor'a bağlanıyor. Kamera zoom bu klipler arasında değişmiyor. SpriteFrames için ek ölçek, atlas margin veya animasyon başına offset tanımlı değil.

Tüm 15 atlasın (idle_calm, walk, run, 11 saldırı/yetenek/tepki atlası ve idle) 8×12 kareleri alpha sınırlarıyla tarandı. Atlaslar 1152×768 ve her kare aynı 96×96 tuvalde. Farklı alfa sınırları poz, pelerin ve uzatılmış uzuvlardan kaynaklanıyor; tek başına anatomik beden ölçeği ölçüsü olarak kullanılmamalı.

| Klip | Kare adedi | Görünür genişlik min–maks | Görünür yükseklik min–maks | Alt alfa sınırı |
|---|---:|---:|---:|---:|
| idle_calm | 96 | 39–44 px | 74–76 px | y=92 |
| walk | 96 | 30–49 px | 65–71 px | y=93–95 |
| run | 96 | 37–67 px | 64–70 px | y=92–96 |
| unarmed attack 1 | 96 | 39–72 px | 72–76 px | y=92 |
| sword attack 1 | 96 | 46–85 px | 68–79 px | y=91–92 |
| hit reaction | 96 | 42–73 px | 73–75 px | y=92 |
| death | 96 | 22–33 px | 8–74 px | y=92 |

Saldırı/yetenek atlasları görünür genişliği silah ve uzanma pozlarıyla artırır. Death klibi çömelme/yere yatma pozunu içerir. Bu kareleri idle bounding box yüksekliğine göre otomatik büyütmek anatomi ve hareket pozunu bozardı; böyle bir normalizasyon yapılmadı. Dodge için ayrı Hero V3 atlası/SpriteFrames animasyonu kaynakta yok; bu nedenle dodge görseli doğrulanmış sayılmaz.

## Ölçüm sınırları ve sonuç

`idle_walk_run_comparison.png` aynı güney yönü, aynı 96×96 hücre ve aynı nearest 2× görüntüleme ile idle/walk/run karelerini karşılaştırır. Rehber çizgileri metadata'daki head/chest/waist/feet noktalarını gösterir. Kök ve sprite scale sabit olduğundan animasyon geçişi Sprite2D ölçeğini değiştirmiyor. Walk/run görünür silueti hareket pozunda genişleyip kısalır; pelerin serbest kalır. Bu anatomik poz değişimidir, transform ölçek değişimi değildir.

Kaynak atlaslarında yürüyüş/koşu alt alfa sınırı idle FeetAnchor y=92'den en fazla 4 px aşağı taşabiliyor; hareket karelerinde bu doğal ayak/pelerin silueti ve ayak kaldırma aralığıdır. Ara turda yürüyüş 0 veya 6 planted-foot karesinde duraklatılır. Doku karelerini yeniden hizalayıp gövdeyi kaydırmak yerine sabit pivot korunur.

Bu denetim kaynak atlas ve Godot sahne transform koduna dayanır. Aynı Android ekranında canlı idle/walk/run görüntüsü, anatomy overlay ölçümü ve animasyon ölçek farkı henüz AVD capture ile belgelenmedi. Karşılaştırma görseli production build'e eklenmez; çizgiler yalnız REVIEW dosyasında bulunur.
