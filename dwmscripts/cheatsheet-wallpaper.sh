#!/bin/sh
# Genereert een wallpaper met een toetsen-cheatsheet als halfdoorzichtig paneel.
# Gebruik: ./cheatsheet-wallpaper.sh [bron.png] [doel.png]
# Daarna: nitrogen --restore (of ~/.config/nitrogen/bg-saved.cfg aanpassen).
set -e
SRC="${1:-$HOME/Pictures/fox3840x2160.png}"
DST="${2:-$HOME/Pictures/fox-cheatsheet.png}"
W=3840; H=2160
PANEL_W=1500; PANEL_H=1250
X=$(( (W-PANEL_W)/2 )); Y=$(( H-PANEL_H-120 ))

convert "$SRC" \
  -fill "rgba(10,10,14,0.80)" -draw "roundrectangle $X,$Y $((X+PANEL_W)),$((Y+PANEL_H)) 40,40" \
  -fill white -font DejaVu-Sans-Bold -pointsize 64 -annotate +$((X+60))+$((Y+90)) "dwm — snelkoppelingen" \
  -font DejaVu-Sans -pointsize 46 \
  -fill "#bbbbbb" -annotate +$((X+60))+$((Y+190)) \
"MOD + p                dmenu
MOD + Shift+Return     terminal (alacritty)
MOD + s                scratchpad-terminal
MOD + Ctrl+s           venster naar scratchpad
MOD + Shift+j / k      movestack (stack roteren)
MOD + Shift+h / l / o  cfact groter / kleiner / reset
MOD + Mod4+u/i/o       gaps aan/uit, ++ , --
MOD + j / k            focus omhoog / omlaag
MOD + h / l            layout / focus links-rechts
MOD + Shift+c          venster sluiten   |   MOD + q  venster killen
MOD + b                bar tonen/verbergen
MOD + Shift+q          dwm afsluiten
VOLLE VOLUMEKNOPPEN    volume + OSD (dunst)
elke tag               onthoudt eigen layout (pertag)" \
  "$DST"
echo "klaar: $DST"
