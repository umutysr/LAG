from pathlib import Path
from PIL import Image, ImageFilter, ImageOps, ImageDraw
import math

ROOT = Path(__file__).resolve().parents[1]
icon = Image.open(ROOT / "game/assets/icons/hooded_reference.png").convert("RGB")

# Store a Play-ready square master with restrained value lift so the cyan eyes
# and gold ring survive launcher downscaling.
icon.resize((512, 512), Image.Resampling.LANCZOS).save(ROOT / "REVIEW/stage_04_7/launcher_icon.png", optimize=True)

# Extract the cyan gaze for the first-launch black-screen reveal.
eye_src = icon.crop((470, 565, 790, 655)).resize((320,90),Image.Resampling.LANCZOS).convert("RGBA")
ep = eye_src.load()
for x in range(eye_src.width):
    for y in range(eye_src.height):
        r,g,b,a = ep[x,y]
        strength = max(0,min(255,int((min(g,b)-95)*1.65))) if g > r*1.8 and b > r*1.9 else 0
        ep[x,y] = (r,g,b,strength)
eye_src.save(ROOT / "game/assets/menu/intro_eyes.png",optimize=True)

# Adaptive foreground: remove only connected teal background pixels; keep the
# black hood interior and gold ring. The generous inset survives common masks.
src = icon.resize((360, 360), Image.Resampling.LANCZOS)
rgba = src.convert("RGBA")
pix = rgba.load()
w, h = src.size
allowed = [[False] * h for _ in range(w)]
for x in range(w):
    for y in range(h):
        r, g, b, _ = pix[x, y]
        mx, mn = max(r, g, b), min(r, g, b)
        sat = (mx - mn) / max(mx, 1)
        # Background is blue-green; the robe is red and metal is yellow.
        allowed[x][y] = (g > r * 1.04 and b > r * 1.08 and sat > 0.12 and g > 22)
seen = set()
stack = []
for x in range(w):
    stack.extend([(x, 0), (x, h - 1)])
for y in range(h):
    stack.extend([(0, y), (w - 1, y)])
while stack:
    x, y = stack.pop()
    if x < 0 or y < 0 or x >= w or y >= h:
        continue
    if (x, y) in seen or not allowed[x][y]:
        continue
    seen.add((x, y))
    stack.extend(((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
for x, y in seen:
    r, g, b, _ = pix[x, y]
    # soften only the boundary pixel to avoid a teal fringe
    pix[x, y] = (r, g, b, 0)
mask = rgba.getchannel("A").filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.55))
rgba.putalpha(mask)
fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
fg.alpha_composite(rgba, (36, 36))
fg.save(ROOT / "game/assets/icons/adaptive_foreground.png", optimize=True)
Image.new("RGB", (432, 432), (3, 32, 37)).save(ROOT / "game/assets/icons/adaptive_background.png", optimize=True)
mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
mono.putalpha(fg.getchannel("A"))
mono.putalpha(mono.getchannel("A").point(lambda a: 255 if a > 32 else 0))
white = Image.new("RGBA", mono.size, (238, 235, 218, 0))
white.putalpha(mono.getchannel("A"))
white.save(ROOT / "game/assets/icons/adaptive_monochrome.png", optimize=True)

# Low-resolution pixel clustered menu art, retaining the original generated master.
master = Image.open(ROOT / "game/assets/menu/dungeon_master.png").convert("RGB")
pixel = master.resize((384, 576), Image.Resampling.LANCZOS).quantize(colors=72, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
pixel.resize((768, 1152), Image.Resampling.NEAREST).save(ROOT / "game/assets/menu/dungeon_menu.png", optimize=True)
pixel.resize((512, 768), Image.Resampling.NEAREST).save(ROOT / "REVIEW/stage_04_7/main_menu.png", optimize=True)
Image.open(ROOT / "game/assets/icons/hooded_reference.png").convert("RGB").resize((512,512),Image.Resampling.LANCZOS).save(ROOT / "game/assets/ui/app_icon.png",optimize=True)

death_master = Image.open(ROOT / "game/assets/menu/dungeon_death_master.png").convert("RGB")
death_pixel = death_master.resize((384,576),Image.Resampling.LANCZOS).quantize(colors=72,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).convert("RGB")
death_pixel.resize((768,1152),Image.Resampling.NEAREST).save(ROOT / "game/assets/menu/dungeon_death.png",optimize=True)
death_pixel.resize((512,768),Image.Resampling.NEAREST).save(ROOT / "REVIEW/stage_04_7/death_menu.png",optimize=True)

# Tall boot splash using the same palette and a quiet, code-safe upper field.
splash = pixel.resize((432, 648), Image.Resampling.LANCZOS).convert("RGBA")
shade = Image.new("RGBA", splash.size, (1, 9, 13, 0))
alpha = Image.new("L", splash.size)
draw = ImageDraw.Draw(alpha)
for y in range(splash.height):
    a = int(90 * (1 - y / splash.height))
    draw.line((0, y, splash.width, y), fill=a)
shade.putalpha(alpha)
splash = Image.alpha_composite(splash, shade)
splash.resize((432, 648), Image.Resampling.LANCZOS).save(ROOT / "REVIEW/stage_04_7/splash_screen.png", optimize=True)
print("Created 512 Play icon, adaptive layers, pixel-cluster menu art, and splash.")
