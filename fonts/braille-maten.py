#!/usr/bin/env python3
"""Rijtjes braille-CPU-cellen in de maten die dwm/Xft echt zou tekenen.

dwm tekent met Xft op de screen-DPI van deze X-server (162 dpi; er staat geen
Xft.dpi in xrdb).  Xft rekent punten naar pixels als px = pt * dpi / 72, dus
"N pt" in config.h is hier N * 2,25 px.  De balk is 33 px hoog, want
dw.c:3971 doet bh = drw->fonts->h + 2 en drw->fonts is fonts[0] (monospace 10).
drw.c:578 centreert elke font-run verticaal in die balkhoogte, dus een te groot
font wordt afgekapt.

Zonder deze proef de balk te herstarten: PIL gebruikt dezelfde FreeType-engine
als Xft, dus de glyphmaten komen overeen met wat dwm tekent.
"""
import sys
from PIL import Image, ImageDraw, ImageFont

DPI = 162.0
BAR_H = 33
SCALE = 2
BG = (0x22, 0x22, 0x22)
FG = (0xbb, 0xbb, 0xbb)
DIM = (0x88, 0x88, 0x88)
BAD = (0xc0, 0x50, 0x50)
OK = (0x60, 0xa8, 0x60)

ADWAITA = "/usr/share/fonts/AdwaitaMono-Regular.ttf"
NOTO = "/usr/share/fonts/noto/NotoSansMono-Regular.ttf"

CELLS = "\u287f\u2802"   # echte output van /opt/dwmblocks/sb-cpubars zojuist
FULL = "\u28ff\u28ff"    # alle 16 cores boven de drempel
CONTEXT = "T +91.1C  "   # buitentemperatuur-blok, in monospace 10

sizes = [10, 11, 12, 13, 14, 15, 16, 18, 20]
W = 1000
rows = len(sizes) + 1
img = Image.new("RGB", (W * SCALE, rows * BAR_H * SCALE), BG)
d = ImageDraw.Draw(img)


def f(path, pt):
    return ImageFont.truetype(path, round(pt * DPI / 72))


def bl(fnt, top):
    """drw.c:578: ty = y + (bh - font->h)/2 + ascent.

    Let op: PIL tekent op de BOVENKANT van de tekst, Xft op de basislijn,
    dus van die ty moet nog de ascent af.
    """
    a, dsc = fnt.getmetrics()
    return (top + int((BAR_H - (a + dsc)) / 2) + a - a) * SCALE


def inkt(fnt):
    """echte inkt-hoogte van de braille-cel, binnen een balk van BAR_H px"""
    a, dsc = fnt.getmetrics()
    ty = int((BAR_H - (a + dsc)) / 2) + a
    probe = Image.new("L", (120, 200), 0)
    ImageDraw.Draw(probe).text((10, 100 + ty - a), FULL, font=fnt, fill=255)
    bb = probe.getbbox()
    top, bot = bb[1] - 100, bb[3] - 1 - 100
    return top, bot


body = f(NOTO, 10)

y = 0
d.text((8 * SCALE, (y + 9) * SCALE),
       "balkhoogte 33 px  |  Adwaita Mono (3e font in fonts[]) in maten",
       font=body, fill=DIM)
y += BAR_H
for pt in sizes:
    cell = f(ADWAITA, pt)
    px = round(pt * DPI / 72)
    ch = sum(cell.getmetrics())
    top, bot = inkt(cell)
    clipped = top < 0 or bot > BAR_H - 1
    d.text((8 * SCALE, bl(body, y)), "%2dpt" % pt, font=body, fill=DIM)
    d.text((70 * SCALE, bl(body, y)), "%2dpx" % px, font=body, fill=DIM)
    x = 120
    d.text((x * SCALE, bl(body, y)), CONTEXT, font=body, fill=FG)
    x += d.textlength(CONTEXT, font=body) / SCALE
    d.text((x * SCALE, bl(cell, y)), CELLS, font=cell, fill=FG)
    x += d.textlength(CELLS, font=cell) / SCALE + 14
    d.text((x * SCALE, bl(cell, y)), FULL, font=cell, fill=OK)
    x += d.textlength(FULL, font=cell) / SCALE + 14
    d.text((x * SCALE, bl(body, y)),
           "inkt rijk t/m %2dpx  %s" % (bot, "AFGEKAPT" if clipped else "past"),
           font=body, fill=BAD if clipped else DIM)
    d.line([(0, (y + BAR_H) * SCALE - 1), (W * SCALE, (y + BAR_H) * SCALE - 1)],
           fill=(0x33, 0x33, 0x33))
    y += BAR_H

out = sys.argv[1] if len(sys.argv) > 1 else "braille-maten.png"
img.save(out)
print("geschreven:", out)
