"""imf2png.py FILE.imf NAME SIZE OUT.png: render one Xconq imf colour image with its mask."""
import re, sys
from PIL import Image
src, name, size, out = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
text = open(src).read()
for m in re.finditer(r'\(imf "([^"]+)" \(\((\d+) (\d+)\)', text):
    if m.group(1) == name and int(m.group(2)) == size:
        body = text[m.end():]
        body = body[:body.find('(imf ')] if '(imf ' in body else body
        break
else:
    sys.exit("image not found")
named = {"white": (255, 255, 255), "black": (0, 0, 0)}
pal = {}
for p in re.finditer(r'\((\d+) (?:(white|black)|(\d+) (\d+) (\d+))\)', body.split('(mono')[0]):
    pal[int(p.group(1))] = named[p.group(2)] if p.group(2) else tuple(int(p.group(k)) >> 8 for k in (3, 4, 5))
ps = int(re.search(r'pixel-size (\d+)', body).group(1))
colour = body.split('(palette')[1].split('(mono')[0].split('(mask')[0]
rows = [r for s in re.findall(r'"([0-9a-fA-F/]+)"', colour) for r in s.split('/')]
mask = re.search(r'\(mask "([^"]+)"', body)
mrows = mask.group(1).split('/') if mask else None
im = Image.new("RGBA", (size, size))
for y, row in enumerate(rows[:size]):
    bits = bin(int(row, 16))[2:].zfill(len(row) * 4)
    mbits = bin(int(mrows[y], 16))[2:].zfill(size) if mrows else "1" * size
    for x in range(size):
        v = int(bits[x * ps:(x + 1) * ps], 2)
        a = 255 if mbits[x] == "1" else 0
        im.putpixel((x, y), pal.get(v, (0, 0, 0)) + (a,))
im.save(out)
