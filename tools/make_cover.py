#!/usr/bin/env python3
"""Builds assets/cover.png (630 by 500) from a 1x game frame and the DINOBYTE font.

Usage: tools/make_cover.py FRAME.png
Make the frame with: node tools/shot.mjs "http://localhost:8000/#seed=11&keys=e&mob=1,4" frame.png 1
"""
import sys
from PIL import Image

ROOT = __file__.rsplit("/tools/", 1)[0]
font = Image.open(f"{ROOT}/assets/fonts/dbyte_1x.png").convert("RGBA")


def text(img, x, y, s, rgb, k):
    for i, ch in enumerate(s.encode("cp437")):
        g = font.crop(((ch % 16) * 6, (ch >> 4) * 8, (ch % 16) * 6 + 6, (ch >> 4) * 8 + 8))
        tint = Image.new("RGBA", g.size, rgb + (255,))
        mask = g.split()[3] if g.mode == "RGBA" else g.convert("L")
        glyph = Image.new("RGBA", g.size, (0, 0, 0, 0))
        glyph.paste(tint, (0, 0), mask)
        glyph = glyph.resize((6 * k, 8 * k), Image.NEAREST)
        img.alpha_composite(glyph, (x + i * 6 * k, y))


def centre(img, y, s, rgb, k):
    text(img, (img.width - len(s) * 6 * k) // 2, y, s, rgb, k)


frame = Image.open(sys.argv[1]).convert("RGBA")
cover = Image.new("RGBA", (630, 500), (11, 11, 11, 255))
centre(cover, 18, "WELCOME GIFT OF SPLORR!!", (255, 215, 90), 3)
centre(cover, 56, "We come in peace. Probably.", (138, 134, 112), 2)
town = frame.crop((0, 16, 240, 208)).resize((480, 384), Image.NEAREST)  # the map, without HUD or messages
cover.alpha_composite(town, (75, 96))
cover.convert("RGB").save(f"{ROOT}/assets/cover.png")
print("wrote assets/cover.png", cover.size)
