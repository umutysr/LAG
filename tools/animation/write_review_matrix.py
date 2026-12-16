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
    "- Aktif gövde pozu: 40/40 yetenek için farklı ana poz kaynağı; her aktif seviye için 5 farklı seviye pozu (200 dosya) üretildi ve Godot `SpriteFrames` kliplerine bağlandı.",
    "- Aktif ses: 40/40 WAV dosyası var; çalışma zamanı tetik sesi W03 için doğrulandı. Diğer 39 sesin çalışma zamanı oynatımı henüz tek tek denenmedi.",
    "- Pasifler: 80/80 için tetik/motion/ses/seviye tarifleri katalogda; pasif tetik animasyonları ve 400 seviye görseli oyuna bağlanmadı.",
    "- Gerçek cihaz/emülatör videosunda bu değişiklikler ayrıca doğrulanmadı. Smoke test W03 seviye 3 pozunu, animasyon olayında hasarı ve sesi doğrular.", "",
    "## Her yeteneğin inceleme durumu", "",
    "| Kimlik | Tür | İsim | Gerçek olay / hareket tarifi | Ses kaynağı | Seviye 1→5 motifleri | Runtime durumu |",
    "|---|---|---|---|---|---|---|",
]
for code in sorted(data["profiles"]):
    p = data["profiles"][code]
    motifs = " → ".join(s["motif_tr"] for s in p["stages"])
    runtime = "Poz+ses: W03 test edildi; diğerleri kodda bağlı, tekil test bekliyor" if code == "W03" else "Seviye pozları/klip bağlı; gerçek oynatım ayrı test edilmedi" if p["type"] == "active" else "Tarif profilde; runtime tetik animasyonu ve seviye görseli eksik"
    lines.append(f"| {code} / {p['bible_code']} | {p['type']} | {p['name_tr']} | {p['motion_description_tr']} | `{code}.wav` · {p['audio_cue_tr']} | {motifs} | {runtime} |")
lines += ["", "## Görsel önizleme", "", "- Aktif seviye pozları: `../previews/animation_bible/active_level_pose_comparison.png`.", "- Kaynak yetenek ana pozları: `../previews/animation_bible/active_pose_contact_sheet.png`.", "- Kaynak çizim sayfaları: `../art_source/animations/ability_keyposes/`.", "", "Bu matris içerik kaynağı ve doğrulama durumunu ayırır; profil bulunması, runtime animasyonunun tamamlandığı anlamına gelmez.", ""]
(out_dir / "ABILITY_ANIMATION_MATRIX.md").write_text("\n".join(lines), encoding="utf-8")
print(f"WROTE {out_dir / 'ABILITY_ANIMATION_MATRIX.md'} ({len(data['profiles'])} abilities)")
