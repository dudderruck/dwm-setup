#!/bin/sh
# blank-guard.sh — keep the screen on while something is playing fullscreen.
#
# Why: the session locks and blanks after 15 minutes of idle through
# "xset s 900" / "xset dpms 900" in ~/.xinitrc plus xss-lock. Idle means "no
# keyboard and no mouse", so a 20-minute YouTube video ends in a black panel
# and a password prompt. A browser (Chromium, Firefox) cannot prevent that
# here: it asks the session bus for org.freedesktop.ScreenSaver, and nothing on
# this dwm session owns that name, so the request goes nowhere.
#
# What this does instead: every POLL seconds it looks at the focused window and
# asks dwm whether it is fullscreen. dwm writes the fullscreen state into the
# window's _NET_WM_STATE property (dwm.c:3744 and friends), and a browser that
# puts a video fullscreen asks dwm through _NET_WM_STATE client messages
# (dwm.c:1492), so the property is the reliable signal, and xprop is the only
# tool needed. While such a window exists the screen-saver and DPMS timers are
# switched off; when it is gone the original 15-minute timers come back.
#
# Manual locking still works the whole time: MOD+Shift+l runs xsecurelock
# directly, it does not depend on the screensaver timer.
#
# Start it through autostart[] in dwm/config.h (long-running, like dwmblocks).
# Test it from a terminal:
#
#   sh ~/dwm-setup/dwmscripts/blank-guard.sh -t      # one check + report, exit

set -u

POLL=5
TIMERS="on"                 # what "xset s" is set back to
SAVER="900 900"             # xset s <timeout> <interval>
DPMS="900 900 900"          # xset dpms <standby> <suspend> <off>
# Read the current state instead of assuming it, so the script can be restarted
# (or run once with -t) without leaving the timers in the wrong state.
blanks_off=$(xset q | grep -q "DPMS is Enabled" && echo 0 || echo 1)

if [ "${1:-}" = "-t" ]; then
	POLL=0
fi

fullscreen_win() {
	# _NET_ACTIVE_WINDOW on the root window, then that window's _NET_WM_STATE.
	win=$(xprop -root -notype _NET_ACTIVE_WINDOW 2>/dev/null |
		awk '{print $NF}')
	[ -n "$win" ] || return 1
	xprop -id "$win" -notype _NET_WM_STATE 2>/dev/null |
		grep -q "NET_WM_STATE_FULLSCREEN"
}

apply() {
	# $1 = 1 to keep the screen awake, 0 to restore the timers
	if [ "$1" = 1 ] && [ "$blanks_off" = 0 ]; then
		xset s off -dpms
		blanks_off=1
		[ "$POLL" = 0 ] && echo "fullscreen window: screen blanks disabled"
	elif [ "$1" = 0 ] && [ "$blanks_off" = 1 ]; then
		xset s "$TIMERS" s "$SAVER" dpms "$DPMS"
		blanks_off=0
		[ "$POLL" = 0 ] && echo "no fullscreen window: 15 min timers restored"
	elif [ "$POLL" = 0 ]; then
		echo "no fullscreen window: timers already active"
	fi
}

if [ "$POLL" = 0 ]; then
	fullscreen_win && apply 1 || apply 0
	exit 0
fi

while :; do
	if fullscreen_win; then
		apply 1
	else
		apply 0
	fi
	sleep "$POLL"
done
