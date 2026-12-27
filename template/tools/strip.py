#!/usr/bin/env python3
# strip.py [--hex] PICTURE.png: reads the debug strip from a picture of the simulator or a screenshot of the MiSTer.
# The strip (rtl/video.sv) is a row of 40 squares at the top: green = 1, red = 0, bit 39 on the left. It shows
# signals of the running core without a logic analyser. Also a module: read_png(), read_strip().
# Shared by all cores (change it in mister-kit and run mister-sync).
import struct, sys, zlib

BITS, PITCH, LIT, TOP, BOTTOM, WIDTH = 40, 16, 12, 8, 20, 640   # as drawn by rtl/video.sv on a 640 pixel line


def read_png(name):
    """Returns (width, height, rows); a row is a bytearray of R, G, B. 8-bit RGB or RGBA, not interlaced."""
    data = open(name, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG file"
    pos, idat = 8, b""
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos : pos + 8])
        body = data[pos + 8 : pos + 8 + n]
        pos += 12 + n
        if kind == b"IHDR":
            w, h, depth, colour, _, _, lace = struct.unpack(">IIBBBBB", body)
            assert depth == 8 and colour in (2, 6) and lace == 0, "only 8-bit RGB/RGBA PNG without interlace"
            bpp = 3 if colour == 2 else 4
        elif kind == b"IDAT":
            idat += body
    raw = zlib.decompress(idat)
    line, rows, prev = w * bpp, [], bytearray(w * bpp)
    for y in range(h):
        f = raw[y * (line + 1)]
        cur = bytearray(raw[y * (line + 1) + 1 : (y + 1) * (line + 1)])
        if f == 1:
            for i in range(bpp, line):
                cur[i] = (cur[i] + cur[i - bpp]) & 255
        elif f == 2:
            for i in range(line):
                cur[i] = (cur[i] + prev[i]) & 255
        elif f == 3:
            for i in range(line):
                cur[i] = (cur[i] + (((cur[i - bpp] if i >= bpp else 0) + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(line):
                a = cur[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                cur[i] = (cur[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        prev = cur
        rows.append(cur if bpp == 3 else bytearray(v for i, v in enumerate(cur) if i % 4 != 3))
    return w, h, rows


def read_strip(picture):
    """The strip as a number, or None when the picture has no strip. picture = file name or result of read_png."""
    w, h, rows = read_png(picture) if isinstance(picture, str) else picture
    sx, sy = w / WIDTH, h / (WIDTH * 9 / 16) if w != WIDTH else 1
    y = min(h - 1, int((TOP + BOTTOM) / 2 * sy))
    value = 0
    for i in range(BITS):
        x = int((i * PITCH + LIT / 2) * sx)
        r, g, b = rows[y][x * 3 : x * 3 + 3]
        if g > 180 and r < 120 and b < 120:
            bit = 1
        elif r > 140 and g < 90 and b < 90:
            bit = 0
        else:
            return None
        value = value << 1 | bit
    return value


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1:
        sys.exit("usage: strip.py [--hex] PICTURE.png")
    v = read_strip(args[0])
    if v is None:
        sys.exit("no debug strip in " + args[0])
    if "--hex" in sys.argv:
        print(f"{v:010X}")
    else:
        print(f"strip {v:010X}  " + " ".join(f"{v >> s & 255:08b}" for s in (32, 24, 16, 8, 0)))
