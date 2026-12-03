"""png2nexttiff.py IN.png OUT.tiff: write an uncompressed 8-bit RGBA TIFF with associated
(premultiplied) alpha, the form that NEXTSTEP/OPENSTEP NSImage reads."""
import struct, sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGBA")
w, h = im.size
data = bytearray()
for r, g, b, a in im.getdata():
    data += bytes((r * a // 255, g * a // 255, b * a // 255, a))
entries = []  # tag, type, count, value-or-offset
hdr = 8
ifd_off = hdr + len(data)
n_tags = 11
extra_off = ifd_off + 2 + n_tags * 12 + 4
bps_off = extra_off
entries = [
    (256, 3, 1, w), (257, 3, 1, h), (258, 3, 4, bps_off), (259, 3, 1, 1),
    (262, 3, 1, 2), (273, 4, 1, hdr), (277, 3, 1, 4), (278, 3, 1, h),
    (279, 4, 1, len(data)), (284, 3, 1, 1), (338, 3, 1, 1),
]
out = bytearray(b"MM\x00\x2a" + struct.pack(">I", ifd_off)) + data
out += struct.pack(">H", len(entries))
for tag, typ, cnt, val in entries:
    if typ == 3 and cnt == 1:
        out += struct.pack(">HHIHH", tag, typ, cnt, val, 0)
    else:
        out += struct.pack(">HHII", tag, typ, cnt, val)
out += struct.pack(">I", 0)
out += struct.pack(">HHHH", 8, 8, 8, 8)
open(sys.argv[2], "wb").write(out)
