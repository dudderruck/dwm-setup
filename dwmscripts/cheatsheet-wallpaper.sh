#!/bin/bash
# Generates a wallpaper with a keybinding cheat sheet as a translucent panel.
# Usage: ./cheatsheet-wallpaper.sh [source.png] [target.png]
#
# Layout: two columns at FIXED x positions, line by line, in a monospace
# font. It used to be one annotate block with spaces in DejaVu-Sans (variable
# width) -> the second column went ragged.
# Everything sits in ONE magick call: repeated calls on a 4K PNG cost
# seconds per line.
set -e
SRC="${1:-$HOME/Pictures/fox3840x2160.png}"
DST="${2:-$HOME/Pictures/fox-cheatsheet.png}"
W=3840; H=2160
PANEL_W=2680; PANEL_H=1180
X=$(( (W-PANEL_W)/2 )); Y=$(( H-PANEL_H-100 ))

# Fixed grid in px
LEAD=56                 # line height
TITLE_Y=$((Y+110))
SUB_Y=$((Y+180))
HEAD_Y=$((Y+290))
BODY_Y=$((Y+370))
COL1_X=$((X+90))        # x of the keys, column 1
COL2_X=$((X+1420))      # x of the keys, column 2
DESC_OFF=580            # width of the key part (x of the description)
KEYFONT="DejaVu-Sans-Mono-Bold"
TXTFONT="DejaVu-Sans-Mono"

# per line: "keys|description"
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
