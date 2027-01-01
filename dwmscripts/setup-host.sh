#!/bin/bash
# setup-host.sh — detect this machine and write its two config files.
#
#   config/hosts/<hostname>   which sensor, which weather places, which NICs
#   dwmblocks/blocks.h        which blocks appear in the bar
#
# Run it from the top of the repo, once per machine:
#
#   cd ~/dwm-setup && bash dwmscripts/setup-host.sh
#
# It asks a question per item, and every question already shows what the
# detection found, so Enter usually accepts the right answer. Existing files are
# kept as <name>.bak before they are overwritten. Nothing is installed: the
# script only writes files inside the repo, you still run steps 7 and 7b.
#
# Non-interactive (accepts every detection, useful in a container or when you
# just want to see what it would write):
#
#   bash dwmscripts/setup-host.sh --yes
set -u
REPO=$(cd "$(dirname "$0")/.." && pwd)
YES=0
[ "${1:-}" = "--yes" ] && YES=1

# answer <prompt> <default>  -> prints the answer
answer () {
	local reply
	if [ $YES = 1 ]; then printf '%s\n' "$2"; return; fi
	printf '%s [%s] ' "$1" "$2" >&2   # stderr: answer() runs in $(...)
	read -r reply || reply=""
	printf '%s\n' "${reply:-$2}"
}

# yes_or_no <prompt> <yes|no>
yes_or_no () {
	local reply
	if [ $YES = 1 ]; then [ "$2" = yes ] && return 0 || return 1; fi
	while :; do
		printf '%s [%s] ' "$1" "$([ "$2" = yes ] && echo "Y/n" || echo "y/N")" >&2
		read -r reply || reply="$2"
		case "${reply:-$2}" in
			[Yy]*) return 0 ;;
			[Nn]*) return 1 ;;
			"")  [ "$2" = yes ] && return 0 || return 1 ;;
		esac
	done
}

# "hostname" comes from inetutils, which a minimal install does not always have;
# uname -n gives the same nodename and is always there.
host=$(hostname 2>/dev/null || true)
[ -n "$host" ] || host=$(uname -n)
case "$host" in ''|*[!A-Za-z0-9._-]*) host="unknown-host" ;; esac
echo "== $host =="

# ---- 1. temperature sensor ----------------------------------------------
# Chip names are exactly what sb-temp wants, bus suffix included.
chips=$(sensors 2>/dev/null | awk '/^[^ \t].*:$/ {sub(/:$/,""); print $1}')
[ -n "$chips" ] || chips=$(sensors 2>/dev/null | awk '/^[A-Za-z0-9]+-[a-z0-9]+-[0-9a-f]+/ {print $1}')
if [ -z "$chips" ]; then
	echo "no sensors output (is lm_sensors installed and loaded?)"
	chip=""
else
	echo "sensors found:"
	printf '  %s\n' $chips
	# Default = the chip that reports a package-level label, because that is the
	# one sb-temp wants; the plain first chip can be acpitz (motherboard, not CPU).
	best=""
	for c in $chips; do
		case "$(sensors "$c" 2>/dev/null)" in
			*Package\ id*|*Tctl*|*Tccd1*) best="$c"; break ;;
		esac
	done
	[ -n "$best" ] || best=$(printf '%s\n' $chips | head -1)
	chip=$(answer "sensor for the temperature block" "$best")
fi

# ---- 2. hardware that decides which blocks make sense -------------------
bat=$(find /sys/class/power_supply -maxdepth 1 -name 'BAT*' -print -quit 2>/dev/null)
ethlist=$(ls /sys/class/net 2>/dev/null | grep -E '^(en|eth)' | grep -vE '^(docker|virbr|br-)' | tr '\n' ' ')
wallist=$(ls /sys/class/net 2>/dev/null | grep -E '^(wl|wlan)' | tr '\n' ' ')
threads=$(nproc 2>/dev/null || echo 1)

echo "battery:    ${bat:-none}      (a percentage block only makes sense with one)"
echo "ethernet:   ${ethlist:-none}"
echo "wifi:       ${wallist:-none}"
echo "threads:    $threads"

eth=""
if [ -n "$ethlist" ]; then
	eth=$(answer "ethernet interface (empty = none)" "$(printf '%s' "$ethlist" | awk '{print $1}')")
fi
wlan=$(answer "wifi interface (empty = none)" "$(printf '%s' "$wallist" | awk '{print $1}')")

# One braille cell holds 8 dots: below 9 threads a single cell already shows
# every core, and laptops rarely load all of them, so the threshold drops.
if [ "$threads" -le 8 ]; then dflt=15; else dflt=25; fi
thr=$(answer "braille load threshold in percent" "$dflt")

# ---- 3. weather ----------------------------------------------------------
loc1=$(answer "weather location 1 (empty = no weather block)" "Burum")
loc2=$(answer "weather location 2 (empty = drop that block)" "")

# ---- 3b. idle sleep ------------------------------------------------------
# A machine with a battery usually travels in a bag and should not stay awake
# there; a desktop may keep running. See dwmscripts/idle-hint.sh, step 10d.
if [ -n "$bat" ]; then dflt=30; else dflt=60; fi
idlemin=$(answer "suspend after how many idle minutes (0 = never)" "$dflt")

# ---- 4. write config/hosts/<hostname> -----------------------------------
conf="$REPO/config/hosts/$host"
[ -f "$conf" ] && cp "$conf" "$conf.bak"
{
	echo "# hosts/$host — written by dwmscripts/setup-host.sh on $(date '+%Y-%m-%d')."
	echo "# Safe to edit by hand; config/common.sh holds everything not set here."
	echo ""
	if [ -n "$chip" ]; then
		echo "TEMP_SENSOR=\"$chip\""
	else
		echo "TEMP_SENSOR=\"\"            # empty = sb-temp guesses Tccd1/Tctl/Package id 0/Tdie/temp1"
	fi
	echo ""
	echo "WEATHER_LOC1=\"$loc1\""
	echo "WEATHER_LOC2=\"$loc2\""
	echo ""
	echo "NET_ETH=\"$eth\""
	echo "NET_WLAN=\"$wlan\""
	echo ""
	echo "CPU_THRESHOLD=\"$thr\"            # $threads threads detected"
	echo ""
	echo "IDLE_SUSPEND_MIN=\"$idlemin\"      # 0 = never sleep by itself (step 10d)"
} > "$conf"
echo "wrote $conf"

# ---- 5. which blocks in the bar -----------------------------------------
# The block lines are copied VERBATIM from dwmblocks/blocks.def.h, so the icon,
# the interval and the signal number can never drift away from the reference
# file. Keys are matched against the command in each line.
defh="$REPO/dwmblocks/blocks.def.h"
# Exact command match, so "sb-disk" cannot grab the "sb-disk-root" line: the
# command in blocks.def.h is quoted, the argument here is just the name.
line_for () {
	case "$1" in
		"date ") grep '^	{.*"date ' "$defh" | head -1 ;;
		*) grep -E "^	\{.*\"/opt/dwmblocks/$1\"" "$defh" | head -1 ;;
	esac
}

# pick <label> <yes|no> — ask about one bar item
pick () { yes_or_no "bar: $1?" "$2"; }

SELF=$(mktemp)
trap 'rm -f "$SELF"' EXIT
add () { local l; l=$(line_for "$1"); if [ -n "$l" ]; then printf '%s\n' "$l" >>"$SELF"; else echo "  note: $1 is not in $defh, skipped"; fi; }

pick "cpu temperature"      yes && add sb-temp
pick "braille cpu load"     yes && add sb-cpubars
if [ -n "$bat" ]; then pick "battery" yes && add sb-battery; else
	echo "bar: battery? skipped, no BAT* found"
fi
if [ -n "$eth" ] || [ -n "$wlan" ]; then pick "network" yes && add sb-net; else
	echo "bar: network? skipped, no ethernet or wifi interface found"
fi
pick "disk /"               yes && add sb-disk-root
pick "disk /home"           yes && [ -d /home ] && add sb-disk
pick "pending updates"      yes && add pacupdate
if [ -n "$loc1" ]; then pick "weather 1 ($loc1)" yes && add "sb-weather 1"; fi
if [ -n "$loc2" ]; then pick "weather 2 ($loc2)" yes && add "sb-weather 2"; fi
pick "volume"               yes && add sb-volume
pick "clock"                yes && add "date "

bar="$REPO/dwmblocks/blocks.h"
[ -f "$bar" ] && cp "$bar" "$bar.bak"
{
	sed -n '1,/^static const Block blocks\[\] = {$/p' "$defh"
	cat "$SELF"
	sed -n '/^};$/,$p' "$defh"
} > "$bar"
echo "wrote $bar ($(grep -c '^	{' "$bar") blocks) — build it with: cd dwmblocks && make && sudo make install"
