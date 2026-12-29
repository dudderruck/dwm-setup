#!/usr/bin/env python3
"""Bouwt fonts/BarMaten.ttf: één font met negen braille-cellen, elk op de
ware pixelgrootte die Xft voor een bepaalde fontmaat zou produceren.

Waarom dit nodig is: dwm kiest per teken het EERSTE font in fonts[] dat het
glyph dekt, en de statusregel is één string — één "Adwaita Mono:size=NN" geeft
dus één maat in de balk. Met negen aparte codepoints in één font, waarvan het
glyph al ingebakken is op die maat, laat één extra fonts[]-entry ze naast
elkaar zien, zonder Pango en zonder dwm te patchen.

Rekenwerk voor deze server (162 dpi, gemeten met xdpyinfo):
  Xft: px = pt * 162 / 72 = pt * 2,25
  BarMaten in fonts[] op 14 pt  ->  em = 31,5 px
  bron uni28FF: upem 1000, inkt 78..522 x -152..832  ->  inkthoogte 984/1000 em
  op 14 pt is dat 31,0 px  (komt overeen met de meting in braille-maten.py:
  inkt 0..31 binnen de 33 px balk). Faktor k(pt) = pt * 2,25 / 31,5.

Codepoints: negen vrije BMP private-use plekken. Niet lukraak gekozen:
Adwaita Mono gebruikt U+E0A1..E0A3 en U+E0AE/E0AF zelf al, dus die zijn bezet.
"""
import os
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph, GlyphComponent

SRC = "/usr/share/fonts/Adwaita/AdwaitaMono-Regular.ttf"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "BarMaten.ttf")

DPI = 162.0
BASE_PT = 14                       # maat van BarMaten zelf in fonts[]
SIZES = [10, 11, 12, 13, 14, 15, 16, 18, 20]
EM_PX = BASE_PT * DPI / 72         # 31,5 px
CP_START = 0xE200

f = TTFont(SRC)
glyf, hmtx = f["glyf"], f["hmtx"]
cmap = f.getBestCmap()
upem = f["head"].unitsPerEm

src = cmap[0x28FF]
gsrc = glyf[src]
xmin, ymin, xmax, ymax = gsrc.xMin, gsrc.yMin, gsrc.xMax, gsrc.yMax
adv = hmtx[src][0]
cx, cy = (xmin + xmax) / 2, (ymin + ymax) / 2

# vrije private-use codepoints kiezen; bestaand gebruik overslaan
codepoints, cp = [], CP_START
while len(codepoints) < len(SIZES):
    cp += 1
    if cp not in cmap:
        codepoints.append(cp)

order = list(f.getGlyphOrder())
for i, pt in enumerate(SIZES):
    k = (pt * DPI / 72) / EM_PX                 # 1,0 bij 14 pt
    name = "uni%04X" % codepoints[i]
    comp = GlyphComponent()
    comp.glyphName = src
    # ARGS_ARE_XY_VALUES | ROUND_XY_TO_GRID | WE_HAVE_A_SCALE | USE_MY_METRICS.
    # Let op: niet 0x0080 (TRANSFORMED) — dat is de variable-font-variant met
    # een transformlijst, en dan wordt de schaal een index in plaats van factor.
    comp.flags = 0x0002 | 0x0004 | 0x0008 | 0x0200
    comp.transform = [[k, 0.0], [0.0, k]]
    comp.x = round(adv / 2 - cx * k)            # inkt blijft horizontaal gecentreerd
    comp.y = round(cy * (1 - k))                # inkt blijft op hoogte in de balk
    g = Glyph()
    g.numberOfContours = -1
    g.components = [comp]
    g.recalcBounds(glyf)
    glyf.glyphs[name] = g
    hmtx.metrics[name] = (adv, 0)
    order.append(name)

f.setGlyphOrder(order)
glyf.numberOfGlyphs = len(order)

# in Alle cmap-subtabellen schrijven: alleen tables[0] aanpassen werd genegeerd,
# fontconfig/Xft pakte de subtable zonder deze codepoints
for sub in f["cmap"].tables:
    for cp, pt in zip(codepoints, SIZES):
        sub.cmap[cp] = "uni%04X" % cp

for nid, val in ((1, "BarMaten"), (4, "BarMaten"), (6, "BarMaten-Regular"),
                 (16, "BarMaten"), (17, "Regular"), (18, "BarMaten")):
    f["name"].setName(val, nid, 3, 1, 0x409)
    f["name"].setName(val, nid, 1, 0, 0)

f.save(OUT)
print("geschreven:", OUT)
for cp, pt in zip(codepoints, SIZES):
    k = (pt * DPI / 72) / EM_PX
    print("  %2dpt  U+%04X  k=%.3f  inkt %.1f px" % (
        pt, cp, k, (ymax - ymin) / upem * EM_PX * k))
