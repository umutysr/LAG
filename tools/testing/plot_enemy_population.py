#!/usr/bin/env python3
"""Render the configured 30-floor enemy population budget from stage02 JSON."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
REVIEW = ROOT / "REVIEW" / "stage_02"
data = json.loads((REVIEW / "enemy_persistence.json").read_text(encoding="utf-8"))
counts = data["floor_counts"]
image = Image.new("RGB", (1280, 1000), "#0b1118")
draw = ImageDraw.Draw(image)
font = ImageFont.load_default(size=20)
small = ImageFont.load_default(size=15)
draw.text((56, 28), "L.A.G.  /  FLOOR ENEMY POPULATION", font=font, fill="#e5c782")
draw.text((56, 62), "Configured persistent records per floor; boss records are tracked separately.", font=small, fill="#9cabb5")
max_count = max(v["normal"] for v in counts.values())
bar_left, bar_max, row_top, row_gap = 155, 820, 110, 27
for floor in range(1, 31):
    item = counts[str(floor)]
    y = row_top + (floor - 1) * row_gap
    draw.text((56, y), f"F{floor:02d}", font=small, fill="#d1d9dc")
    width = round(item["normal"] / max_count * bar_max)
    color = "#45b7c6" if not item["boss"] else "#bb7180"
    draw.rounded_rectangle((bar_left, y - 2, bar_left + width, y + 19), radius=4, fill=color)
    draw.text((bar_left + width + 12, y), str(item["normal"]), font=small, fill="#d1d9dc")
    if item["boss"]:
        draw.text((1080, y), "+ BOSS*", font=small, fill="#eaa56e")
draw.text((56, 930), "* Boss record and gate are reserved. Missing boss content remains explicitly locked.", font=small, fill="#a99e8a")
image.save(REVIEW / "enemy_distribution.png")
