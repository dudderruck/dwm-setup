#!/bin/sh
# idle-hint.sh — tell systemd-logind that this X session is idle, so logind can
# suspend the machine by itself.
#
# Why dwm needs this at all: a desktop environment tells logind when the user
# stepped away (gnome-shell and kscreen do it through SetIdleHint on the session
# object). Here only dwm runs, nothing ever sets that hint, and
# `loginctl show-session $(loginctl | awk 'NR==2{print $1}') -p IdleHint`
# stays "no" forever. So the systemd option that does exactly what is wanted -
# IdleAction=suspend with IdleActionSec=... in /etc/systemd/logind.conf - never
# fires: it counts from the moment the hint flips to yes, and that moment never
# comes. This script is the missing 20 lines: it reads the X idle time and sets
# the hint. It does not implement suspending; logind does that, together with
# locking through xss-lock on PrepareForSleep and the laptop lid rules.
#
# What counts as idle: "no keyboard and no mouse", measured by the X server
# itself (xprintidle reads the same LastUserEventTime that the screensaver
# timer uses, so it agrees with the 15-minute lock in ~/.xinitrc). After
# IDLE_SUSPEND_MIN minutes of that, the hint goes to yes and logind waits its
# own IdleActionSec (1 min in systemd/logind-idle-suspend.conf) before
# suspending. Total: IDLE_SUSPEND_MIN + 1 minutes since the last keypress.
#
# Two things deliberately keep the hint at no, because a machine that is being
# used must not fall asleep:
#   - a focused fullscreen window (mpv, a game). blank-guard.sh disables DPMS
#     for the same window; the X idle counter keeps running while DPMS is off,
#     so this script has to look at the window itself too.
#   - an application that holds org.freedesktop.ScreenSaver.Inhibit() (a
#     browser playing a video in a normal window). That case never reaches this
#     script: screensaver-service.py takes a logind "idle" inhibitor for as long
#     as any ScreenSaver inhibitor is held, and logind skips IdleAction while an
#     idle inhibitor is held.
#
# Start it through autostart[] in dwm/config.h (long-running, like dwmblocks).
# Try it from a terminal, with a threshold of one minute (-t only reports, it
# never sets the hint; without -t this script itself is what suspends):
#
#   IDLE_SUSPEND_MIN=1 sh ~/dwm-setup/dwmscripts/idle-hint.sh -t
#   loginctl show-session "$XDG_SESSION_ID" -p IdleHint -p IdleSince
#   journalctl -b -u systemd-logind | grep -i idle
#
# Needs xprintidle (`extra`) and busctl (part of systemd).

set -u

POLL=15                     # seconds between checks

# Per-machine settings, from the same config file the bar scripts read. An
# IDLE_SUSPEND_MIN in the environment wins over it, so
# "IDLE_SUSPEND_MIN=1 sh idle-hint.sh -t" tests without touching any config.
_env_set=${IDLE_SUSPEND_MIN+yes}      # set-but-empty must stay "off"
_env_min=${IDLE_SUSPEND_MIN:-}
for HOSTCONF in "${DWMSETUP_CONF:-}" "$(dirname "$0")/config" \
                "$(dirname "$0")/../config" /opt/dwmblocks/config; do
	[ -f "$HOSTCONF/host.sh" ] && { . "$HOSTCONF/host.sh"; break; }
done
[ "$_env_set" = yes ] && IDLE_SUSPEND_MIN="$_env_min"
# No colon here: an *empty* value means "off" and must stay empty, while a
# variable that is not set at all falls back to 45.
IDLE_SUSPEND_MIN=${IDLE_SUSPEND_MIN-45}

TEST=0
[ "${1:-}" = "-t" ] && TEST=1

# "0" or empty in config/hosts/<hostname> = this machine never sleeps by itself.
case "$IDLE_SUSPEND_MIN" in
	'' | 0) if [ "$TEST" = 1 ]; then
			echo "IDLE_SUSPEND_MIN is off, this machine never sleeps by itself"
		fi
		exit 0 ;;
esac

command -v xprintidle >/dev/null 2>&1 || {
	echo "idle-hint: xprintidle not installed (pacman -S xprintidle)" >&2
	[ "$TEST" = 1 ] && exit 1 || exit 0
}
command -v busctl >/dev/null 2>&1 || { echo "idle-hint: busctl missing" >&2
	[ "$TEST" = 1 ] && exit 1 || exit 0; }

[ -n "${XDG_SESSION_ID:-}" ] || {
	echo "idle-hint: no XDG_SESSION_ID, not a logind session" >&2
	[ "$TEST" = 1 ] && exit 1 || exit 0
}

session_path=""
find_session_path () {
	# GetSession returns the object path for a session id; deriving it
	# ("_3" + id) works too, but only until an id contains something else.
	session_path=$(busctl --system --no-pager call org.freedesktop.login1 \
		/org/freedesktop/login1 org.freedesktop.login1.Manager GetSession s \
		"$XDG_SESSION_ID" 2>/dev/null | tr -d '"' | awk '{print $2}')
	[ -n "$session_path" ] ||
		session_path="/org/freedesktop/login1/session/_3$XDG_SESSION_ID"
}

fullscreen_win () {
	# Same check as blank-guard.sh: _NET_ACTIVE_WINDOW on the root window,
	# then that window's _NET_WM_STATE (dwm writes the fullscreen flag there).
	win=$(xprop -root -notype _NET_ACTIVE_WINDOW 2>/dev/null | awk '{print $NF}')
	[ -n "$win" ] || return 1
	xprop -id "$win" -notype _NET_WM_STATE 2>/dev/null |
		grep -q "NET_WM_STATE_FULLSCREEN"
}

set_hint () {	# $1 = yes|no
	[ -n "$session_path" ] || find_session_path
	busctl --system --no-pager call org.freedesktop.login1 "$session_path" \
		org.freedesktop.login1.Session SetIdleHint b "$1" >/dev/null 2>&1
}

current_hint () {
	loginctl show-session "$XDG_SESSION_ID" -p IdleHint --value 2>/dev/null
}

if [ "$TEST" = 1 ]; then
	# Report only, never touch the hint. What bit us on 2027-01-01:
	# "IDLE_SUSPEND_MIN=1 ... -t" sets the hint for real, and with
	# IdleActionSec=1min that suspends the machine two minutes later while
	# nobody expects it. On a machine whose suspend path was never verified
	# that looks exactly like a frozen pc. Test mode now says what *would*
	# happen and changes nothing.
	idle=$(xprintidle 2>/dev/null) || { echo "idle-hint: no X display" >&2; exit 1; }
	limit=$(( IDLE_SUSPEND_MIN * 60000 ))
	echo "idle ${idle} ms, threshold ${IDLE_SUSPEND_MIN} min = ${limit} ms"
	if fullscreen_win; then
		echo "focused window is fullscreen: hint would stay no (not changed)"
		exit 0
	fi
	if [ "${idle:-0}" -ge "$limit" ]; then
		echo "idle long enough: would set IdleHint (now: $(current_hint)) - test mode changes nothing"
	else
		echo "not idle long enough: IdleHint stays no (now: $(current_hint))"
	fi
	exit 0
fi

hint=no
while :; do
	idle=$(xprintidle 2>/dev/null) || idle=0
	limit=$(( IDLE_SUSPEND_MIN * 60000 ))
	want=no
	if [ "$idle" -ge "$limit" ] && ! fullscreen_win; then
		want=yes
	fi
	if [ "$want" != "$hint" ]; then
		set_hint "$([ "$want" = yes ] && echo true || echo false)"
		hint=$want
	fi
	sleep "$POLL"
done
