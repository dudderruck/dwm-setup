#!/bin/bash
# Genereert een wallpaper met een toetsen-cheatsheet als halfdoorzichtig paneel.
# Gebruik: ./cheatsheet-wallpaper.sh [bron.png] [doel.png]
#
# Layout: twee kolommen op VASTE x-posities, regel per regel, in een monospace
# lettertype. Vroeger stond alles in één annotate-blok met spaties in
# DejaVu-Sans (variabele breedte) -> de tweede kolom liep scheef ("ragged").
# Alles zit in EEN magick-aanroep: herhaalde aanroepen op een 4K-PNG kosten
# seconden per regel.
set -e
SRC="${1:-$HOME/Pictures/fox3840x2160.png}"
DST="${2:-$HOME/Pictures/fox-cheatsheet.png}"
W=3840; H=2160
PANEL_W=2680; PANEL_H=1180
X=$(( (W-PANEL_W)/2 )); Y=$(( H-PANEL_H-100 ))

# Vast raster in px
LEAD=56                 # lijnhoogte
TITLE_Y=$((Y+110))
SUB_Y=$((Y+180))
HEAD_Y=$((Y+290))
BODY_Y=$((Y+370))
COL1_X=$((X+90))        # x van de toetsen, kolom 1
COL2_X=$((X+1420))      # x van de toetsen, kolom 2
DESC_OFF=580            # breedte van het toetsen-deel (x van de uitleg)
KEYFONT="DejaVu-Sans-Mono-Bold"
TXTFONT="DejaVu-Sans-Mono"

# per regel: "toetsen|uitleg"
COL1="MOD + p|dmenu openen
MOD + Shift+Enter|terminal (alacritty)
MOD + s|scratchpad-terminal
MOD + Enter|venster naar master
MOD + j / k|focus omhoog / omlaag
MOD + pijltjes|focus de richting op
MOD + h / l|master breder / smaller
MOD + i / d|master 1 erbij / eraf
MOD + Shift+j / k|venster in de stack verzetten
MOD + Space|volgende layout
MOD + t / f / m|tile / floating / monocle
MOD + Shift+Space|venster losmaken (float)
MOD + b|balk tonen / verbergen
MOD + Shift+r|dwm herstarten (live)"

COL2="MOD + 1..9|tag kiezen
MOD + Shift+1..9|venster naar tag
MOD + Ctrl+1..9|tag naast de huidige
MOD + Shift+Tab|vorige / volgende tag
MOD + , / .|ander beeldscherm
MOD + Shift+, / .|venster naar scherm
MOD + Alt + Up|volume +5%  (met OSD)
MOD + Alt + Down|volume -5%  (met OSD)
MOD + Alt + m|dempen / aan  (met OSD)
MOD + Alt + 0|gaps uit / aan
elke tag|onthoudt eigen layout"

ARGS=()
add_column () {
	local cx=$1 data=$2 n=0 line k s ly
	while IFS='|' read -r k s; do
		[ -z "$k" ] && continue
		ly=$((BODY_Y + n*LEAD))
		ARGS+=( -font "$KEYFONT" -pointsize 40 -fill '#8ecbff' -annotate "+$cx+$ly" "$k" )
		ARGS+=( -font "$TXTFONT" -pointsize 40 -fill '#e6e6e6' -annotate "+$((cx+DESC_OFF))+$ly" "$s" )
		n=$((n+1))
	done <<< "$data"
}
add_column $COL1_X "$COL1"
add_column $COL2_X "$COL2"

magick "$SRC" \
  -fill "rgba(10,10,14,0.80)" \
  -draw "roundrectangle $X,$Y $((X+PANEL_W)),$((Y+PANEL_H)) 40,40" \
  -font DejaVu-Sans-Bold -pointsize 68 -fill white \
  -annotate "+$((X+70))+$TITLE_Y" "dwm - snelkoppelingen" \
  -font DejaVu-Sans -pointsize 34 -fill "#9aa0a6" \
  -annotate "+$((X+70))+$SUB_Y" "MOD = Windows-toets   |   volume via pactl, melding via dunst" \
  -font DejaVu-Sans-Bold -pointsize 46 -fill "#f2c14e" \
  -annotate "+$COL1_X+$HEAD_Y" "Vensters & indeling" \
  -annotate "+$COL2_X+$HEAD_Y" "Tags, schermen & volume" \
  "${ARGS[@]}" \
  "$DST"

echo "klaar: $DST"
