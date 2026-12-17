#!/usr/bin/env python3
"""Create the honest, per-ability review matrix requested by the Bible."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
data = json.loads((ROOT / "game/resources/catalogs/ability_animation_profiles.json").read_text(encoding="utf-8"))
out_dir = ROOT / "REVIEW"
out_dir.mkdir(exist_ok=True)
lines = [
    "# Ability Animation Review Matrix", "",
    "Source: `ANIMATION_BIBLE.md`. Project identifiers are preserved; Bible `R01–R10` map to existing project `A01–A10`, and `RP01–RP20` map to existing `AP01–AP20`.", "",
    "## Durum özeti", "",
    "- Katalog/profil: 40 aktif + 80 pasif kimliği, tümünde beş seviye motifi (600 kayıt) doğrulandı.",
    "- Aktif gövde pozu: 40/40 özgün temas pozu. Her klipte hazırlık, rüzgâr alma, özgün temas, takip ve toparlanma olmak üzere 5 aşama bulunur; profil süresi temas olayını sürer. Hazırlık/takip/toparlanma kareleri arketipler arasında ortaktır.",
    "- Pasifler: 80/80 tetik profili; her biri beş kümülatif motif karesiyle oyun içi event dispatcher'a bağlı (400 kademe). Tetiklenen seviyenin motifi görünür, animasyon 20/35/45 yüzde zamanlamasıyla kaybolur.",
    "- 120 ayrı WAV kaynağı runtime tetiklerine bağlı. Kapsam testi her aktif kimliğin 5 seviyesinde 5 klip aşamasını (1000 aşama kontrolü), temas olayını ve sesi; her pasif kimliğin 5 motif aşamasını (400 aşama) dispatcher üzerinden denetler.",
    "- Dispatcher 120 kimliğin tamamında test edildi. Mevcut oyunda henüz üretilmeyen mekanik olayların (ör. projectile pierce, elemental chain, resurrection) doğal gameplay üretimi tamamlanmadı; o tetiklerin animasyonu gameplay'de çalışmaz.",
    "- Emülatörde menü/kat doğrulandı, ancak bütün yetenek dizileri emülatörde kayıtlı değil. W03 olay/hasarı ayrıca Godot smoke testinde doğrulandı.", "",
    "## Her yeteneğin inceleme durumu", "",
    "| Kimlik | Tür | İsim | Gerçek olay / hareket tarifi | Ses kaynağı | Seviye 1→5 motifleri | Runtime durumu |",
    "|---|---|---|---|---|---|---|",
]
for code in sorted(data["profiles"]):
    p = data["profiles"][code]
    motifs = " → ".join(s["motif_tr"] for s in p["stages"])
    runtime = "5 seviye × 5 klip aşaması, temas ve ses Godot kapsam testinde geçti; beden ana pozları ortak" if p["type"] == "active" else "5 görsel motif aşaması, dispatcher ve ses Godot kapsam testinde geçti; doğal olay kaynağı eksik olabilir"
    lines.append(f"| {code} / {p['bible_code']} | {p['type']} | {p['name_tr']} | {p['motion_description_tr']} | `{code}.wav` · {p['audio_cue_tr']} | {motifs} | {runtime} |")
lines += ["", "## Görsel önizleme", "", "- Aktif seviye pozları: `../previews/animation_bible/active_level_pose_comparison.png`.", "- Pasif seviye motifleri: `../previews/animation_bible/passive_level_comparison.png`.", "- Kaynak yetenek ana pozları: `../previews/animation_bible/active_pose_contact_sheet.png`.", "- Kaynak çizim sayfaları: `../art_source/animations/ability_keyposes/`.", "- Android kat ekranı: `../previews/animation_bible/android/final_build_first_floor.png`.", "", "Otomatik kapsam testi her kimliğin görsel kaynaklarını oyun sahnesinde çalıştırır; tüm dizilerin Android ekran kaydı ve işitilebilir ses kontrolü henüz yoktur. Aktif yeteneklerin ayrı hitbox/mermi/alan davranışları ile doğal pasif olay kaynakları tamamlanmadığı için animasyon sistemi henüz üretim onaylı değildir.", ""]
(out_dir / "ABILITY_ANIMATION_MATRIX.md").write_text("\n".join(lines), encoding="utf-8")
print(f"WROTE {out_dir / 'ABILITY_ANIMATION_MATRIX.md'} ({len(data['profiles'])} abilities)")
