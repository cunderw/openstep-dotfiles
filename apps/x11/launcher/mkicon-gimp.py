"""mkicon-gimp.py PIXMAPS_H OUT.png: draw the 48x48 GIMP launcher icon as PNG.
PIXMAPS_H is app/pixmaps.h of GIMP 0.54.1. The icon is a canvas with a red stroke and GIMP's
own paintbrush tool image (brush_bits) on it. Convert the PNG with png2nexttiff.py."""
import sys
from PIL import Image, ImageDraw
src = open(sys.argv[1]).read()
rows = src[src.index("brush_bits"):].split("{", 1)[1].split("}", 1)[0]
rows = [r.strip().strip('",') for r in rows.split("\n") if '"' in r]
col = {"a": (40, 40, 40), "b": (150, 100, 50), "e": (110, 110, 110), "g": (210, 210, 210), "h": (250, 250, 250)}
brush = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
for y, r in enumerate(rows):
    for x, c in enumerate(r):
        if c in col: brush.putpixel((x, y), col[c] + (255,))
im = Image.new("RGBA", (48, 48), (0, 0, 0, 0)); dr = ImageDraw.Draw(im)
dr.rectangle((2, 6, 41, 45), fill=(255, 255, 255, 255), outline=(60, 60, 60, 255))
dr.line((6, 40, 12, 32, 18, 38, 24, 30), fill=(200, 30, 30, 255), width=4)
big = brush
im.paste(big, (14, 2), big)
im.save(sys.argv[2])
