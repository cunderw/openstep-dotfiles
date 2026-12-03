"""mkicons.py OUTDIR LINCITY_SRC XCONQ_IMF_PNG_DIR: draw the three 48x48 launcher icons as PNG.
LINCITY_SRC holds colour.pal and icons/. The PNG dir holds xc-city20-c.png and xc-tank-c.png,
made with imf2png.py from Xconq's lib/std-c.imf. Then convert each PNG with png2nexttiff.py."""
import math, random, sys
from PIL import Image, ImageDraw
OUT, LC, XC = sys.argv[1], sys.argv[2], sys.argv[3]
# LinCity: its own university tile (48x48 palette image).
pal = {}
for line in open(LC + "/colour.pal", errors="replace"):
    f = line.split()
    try: i, r, g, b = map(int, f[:4])
    except (ValueError, IndexError): continue
    pal[i] = (r * 255 // 63, g * 255 // 63, b * 255 // 63)
d = open(LC + "/icons/university.csi", "rb").read()
lc = Image.new("RGBA", (48, 48)); lc.putdata([pal.get(x, (0, 0, 0)) + (255,) for x in d])
lc.save(OUT + "/LinCity.png")
# Xconq: a green hex with its own city and tank images.
xc = Image.new("RGBA", (48, 48), (0, 0, 0, 0)); dr = ImageDraw.Draw(xc)
hexpts = [(24 + 23 * math.cos(math.radians(a)), 24 + 23 * math.sin(math.radians(a))) for a in range(0, 360, 60)]
dr.polygon(hexpts, fill=(96, 168, 72, 255), outline=(40, 90, 30, 255))
def clear_white(path):
    im = Image.open(path).convert("RGBA")
    im.putdata([(0, 0, 0, 0) if p[:3] == (255, 255, 255) else p for p in im.getdata()])
    return im
city = clear_white(XC + "/xc-city20-c.png"); tank = clear_white(XC + "/xc-tank-c.png")
xc.paste(city, (8, 0), city); xc.paste(tank, (8, 14), tank)
xc.save(OUT + "/Xconq.png")
# XEphem: a sky dome with stars, a ringed planet and a horizon line.
xe = Image.new("RGBA", (48, 48), (0, 0, 0, 0)); dr = ImageDraw.Draw(xe)
dr.ellipse((1, 1, 46, 46), fill=(10, 20, 70, 255), outline=(200, 200, 200, 255))
random.seed(7)
for _ in range(30):
    x, y = random.randint(6, 41), random.randint(6, 41)
    if (x - 24) ** 2 + (y - 24) ** 2 < 19 ** 2:
        c = random.choice([(255, 255, 255), (255, 255, 160), (180, 200, 255)])
        dr.point((x, y), fill=c + (255,))
for (x1, y1), (x2, y2) in [((12, 16), (18, 12)), ((18, 12), (25, 14)), ((25, 14), (30, 10))]:
    dr.line((x1, y1, x2, y2), fill=(220, 200, 40, 255))
for p in [(12, 16), (18, 12), (25, 14), (30, 10)]:
    dr.rectangle((p[0], p[1], p[0] + 1, p[1] + 1), fill=(255, 255, 255, 255))
dr.ellipse((26, 24, 36, 34), fill=(230, 200, 120, 255))
dr.arc((21, 26, 41, 32), 0, 360, fill=(250, 230, 170, 255))
dr.line((5, 37, 43, 37), fill=(60, 160, 60, 255))
xe.save(OUT + "/XEphem.png")
s = Image.new("RGBA", (300, 100), (170, 170, 170, 255))
for i, n in enumerate(("LinCity", "Xconq", "XEphem")):
    im = Image.open(f"{OUT}/{n}.png").resize((96, 96), Image.NEAREST); s.paste(im, (100 * i + 2, 2), im)
s.save(OUT + "/sheet.png")
