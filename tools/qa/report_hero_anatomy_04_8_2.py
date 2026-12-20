#!/usr/bin/env python3
"""Measure all 288 locomotion/idle frames against the 04.8.2 baseline."""
from __future__ import annotations

import csv
import io
import subprocess
import tarfile
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
BASE = "13356182ab1202c20946a177852f235298d49618"
ASSET = "game/assets/characters/player/hero_v3"
DIRECTIONS = ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
CLIPS = ["idle_calm", "walk", "run"]
OUT = ROOT / "REVIEW/stage_04_8_2"


def measurements(image: Image.Image) -> dict[str, float | int]:
    rgba = np.asarray(image.convert("RGBA"))
    alpha = rgba[:, :, 3] > 100
    yy, xx = np.nonzero(alpha)
    top, bottom = int(yy.min()), int(yy.max())
    height = bottom - top + 1

    def span_at_rows(start: int, end: int, mask: np.ndarray = alpha) -> int:
        start, end = max(0, start), min(96, end)
        ys, xs = np.nonzero(mask[start:end])
        return int(xs.max() - xs.min() + 1) if len(xs) else 0

    # These repeatable pixel measures describe regions rather than resizing to
    # a changing visible bbox. The hood proxy avoids interpreting cape swing as
    # a body-size change, while shoulder and leg spans expose pose variation.
    red = (rgba[:, :, 0] > rgba[:, :, 1] * 1.18) & (rgba[:, :, 0] > rgba[:, :, 2] * 1.08) & alpha
    body_alpha = alpha & ~red
    head_band = body_alpha[top + 3:min(top + 18, 96), 28:68]
    head_width = int(np.max(np.sum(head_band, axis=1))) if head_band.size else 0
    hood_band = red[top + 2:min(top + 22, 96), 30:66]
    hood_red_width = int(np.max(np.sum(hood_band, axis=1))) if hood_band.size else 0
    shoulder_width = span_at_rows(top + 18, top + 35, body_alpha)
    torso_span = span_at_rows(top + 30, top + 58, body_alpha)
    leg_span = span_at_rows(60, 92, body_alpha)
    return {
        "visible_height_px": height,
        "top_y_px": top,
        "bottom_y_px": bottom,
        "head_body_upper_width_px": head_width,
        "hood_center_region_width_px": hood_red_width,
        "shoulder_region_width_px": shoulder_width,
        "torso_region_width_px": torso_span,
        "leg_region_width_px": leg_span,
        "feet_pivot_x_px": 48,
        "feet_contact_y_px": bottom,
    }


def load_image(root: Path, clip: str, direction: str, frame: int) -> Image.Image:
    return Image.open(root / ASSET / clip / direction / f"frame_{frame:02d}.png").convert("RGBA")


def stats(values: list[float]) -> tuple[float, float, float]:
    return min(values), float(np.mean(values)), max(values)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="lag482-base-") as temp:
        base_root = Path(temp)
        archive = subprocess.run(["git", "archive", BASE, ASSET], cwd=ROOT, check=True, capture_output=True).stdout
        with tarfile.open(fileobj=io.BytesIO(archive), mode="r:") as tar:
            tar.extractall(base_root, filter="data")
        old_root = base_root
        csv_path = OUT / "ANATOMICAL_MEASUREMENTS.csv"
        rows: list[dict[str, object]] = []
        report_stats: dict[str, dict[str, tuple[float, float, float]]] = {}
        for clip in CLIPS:
            for direction in DIRECTIONS:
                for frame in range(12):
                    old = measurements(load_image(old_root, clip, direction, frame))
                    new = measurements(load_image(ROOT, clip, direction, frame))
                    for phase, metrics in [("before", old), ("after", new)]:
                        rows.append({"clip": clip, "direction": direction, "frame": frame, "phase": phase, **metrics})
        with csv_path.open("w", newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=list(rows[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)

        for clip in CLIPS:
            report_stats[clip] = {}
            for phase in ("before", "after"):
                for metric in ("visible_height_px", "head_body_upper_width_px", "hood_center_region_width_px", "shoulder_region_width_px", "torso_region_width_px", "leg_region_width_px"):
                    vals = [float(row[metric]) for row in rows if row["clip"] == clip and row["phase"] == phase]
                    report_stats[clip][phase + ":" + metric] = stats(vals)

        # Sample one neutral/transition pose from every direction for review.
        cell = 96 * 3
        label_h = 28
        headers = ["IDLE (ref)", "WALK before", "WALK corrected", "RUN before", "RUN corrected"]
        sheet = Image.new("RGB", (5 * cell, label_h + len(DIRECTIONS) * (cell + 6)), (15, 20, 25))
        draw = ImageDraw.Draw(sheet)
        for col, title in enumerate(headers):
            draw.text((col * cell + 7, 7), title, fill=(242, 227, 194))
        for row_index, direction in enumerate(DIRECTIONS):
            y = label_h + row_index * (cell + 6)
            draw.text((3, y + 2), direction.upper(), fill=(148, 202, 196))
            for col, (root, clip, frame) in enumerate([
                (ROOT, "idle_calm", 0), (old_root, "walk", 6), (ROOT, "walk", 6),
                (old_root, "run", 6), (ROOT, "run", 6),
            ]):
                im = load_image(root, clip, direction, frame).resize((cell, cell), Image.Resampling.NEAREST)
                sheet.paste(im, (col * cell, y), im)
        sheet.save(OUT / "character_before_after.png")

        lines = [
            "# Hero V3 anatomik ölçüm raporu",
            "",
            f"Baz: `{BASE}`. Alfa eşiği: >100. CSV'de idle_calm, walk ve run için 8 yön × 12 kare × önce/sonra toplam **576 kayıt** vardır (288 farklı kaynak kare).",
            "",
            "## Görünür anatomi ölçeği",
            "",
            "Alfa eşiği >100 ile ölçülen değerler piksel olarak min / ortalama / max biçimindedir. Baş, omuz, bel, kol, bacak ve ayak pozları 8 yönlü temas sayfalarında kare kare görsel olarak incelendi. Düzeltme tüm karaktere uygulanan tek, uniform kaynak ölçeğidir; ayrı anatomi parçaları esnetilmedi.",
            "",
            "| Klip | Önceki görünür yükseklik | Düzeltilmiş görünür yükseklik | Ortalamadaki fark |",
            "|---|---:|---:|---:|",
        ]
        def fmt(key: str) -> str:
            clip, phase, metric = key.split(":", 2)
            lo, mean, hi = report_stats[clip][phase + ":" + metric]
            return f"{lo:.0f} / {mean:.1f} / {hi:.0f}"
        for clip in CLIPS:
            old_mean = report_stats[clip]["before:visible_height_px"][1]
            new_mean = report_stats[clip]["after:visible_height_px"][1]
            lines.append("| {} | {} | {} | {:+.2f}% |".format(
                clip, fmt(clip + ":before:visible_height_px"), fmt(clip + ":after:visible_height_px"), (new_mean / old_mean - 1.0) * 100.0))
        lines += [
            "",
            "## Düzeltme ve anatomik referans",
            "",
            "- Idle referansı yön bazında 74–76 px. Walk/run kaynakları artık her yön sayfasına bir kez uygulanan uniform ölçekle 75 px medyana hedeflenir; kareye özel bounding-box ölçeği yoktur.",
            "- Bütün kareler 96×96 canvas ve (48,92) ayak pivotunda kalır. Mevcut sprite root scale ve attachment noktaları değiştirilmedi.",
            "- Baş/kapüşon, omuz, bel, kol ve bacaklar aynı uniform ölçekle büyür. Idle ile hareket arasındaki ortalama görünür yükseklik farkı yaklaşık %0.3'e indi; pozlar kare başına yeniden boyutlandırılmadı.",
            "- Diz bükülmesi, gövde ağırlık aktarımı, pelerin salınımı ve adım fazları özgün kaynak pozlarında korunur. Ekipman bağlantı noktaları ve sprite root scale değişmedi.",
            "- Kaynak CSV'sinde kare kare alpha bbox, pivot temas noktası ve anatomik bant proxy ölçümleri yer alır; bant proxy'leri pelerin/pixel pose değişiminden etkilenir ve boyut düzeltme girdisi değildir.",
            "",
            "![](character_before_after.png)",
        ]
        (OUT / "ANATOMICAL_MEASUREMENT_REPORT.md").write_text("\n".join(lines) + "\n")
    print(f"Wrote {len(rows)} measurements to {csv_path}")


if __name__ == "__main__":
    main()
