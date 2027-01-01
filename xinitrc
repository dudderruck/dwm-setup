#!/bin/sh
#
# xinitrc for this setup — copy it to ~/.xinitrc
#
# Long-running services (dunst, picom, redshift, dwmblocks) start through the
# autostart[] list in dwm/config.h (cool_autostart patch): that list runs once,
# when dwm starts, and dwm does not restart those processes. Only one-off items
# live here. No while-loop any more: MOD+Shift+q quits dwm cleanly.

userresources=$HOME/.Xresources
usermodmap=$HOME/.Xmodmap
sysresources=/etc/X11/xinit/.Xresources
sysmodmap=/etc/X11/xinit/.Xmodmap

if [ -f $sysresources ]; then xrdb -merge $sysresources; fi
if [ -f $sysmodmap ]; then xmodmap $sysmodmap; fi
if [ -f "$userresources" ]; then xrdb -merge "$userresources"; fi
if [ -f "$usermodmap" ]; then xmodmap "$usermodmap"; fi

if [ -d /etc/X11/xinit/xinitrc.d ] ; then
 for f in /etc/X11/xinit/xinitrc.d/?*.sh ; do
  [ -x "$f" ] && . "$f"
 done
 unset f
fi

# One-off items (nothing is restarted on exit)
# Background: feh reads the path from ~/.config/wallpaper (a single line).
# Without that line or without the file nothing is set and the background
# stays black; see INSTALL.md step 10.
wallpaper=$(cat ~/.config/wallpaper 2>/dev/null)
# Two 3840x2160 screens side by side (7680x2160 in total): without
# --no-xinerama feh fills each screen separately, with that flag one image is
# stretched over all 7680 px and a 3840x2160 photo looks blurry/stretched.
[ -f "$wallpaper" ] && feh --bg-fill "$wallpaper" &
flameshot &
# No pavucontrol here: it is an on-demand mixer, started when needed
# (the volume keys talk to PipeWire through pactl, the bar reads the same).

# Screen lock after 15 minutes of idle. Needs two packages (INSTALL.md step 10b):
# pacman -S xsecurelock xss-lock
#
# xsecurelock is the login screen: a blank screen that asks for the user
# password and grabs the keyboard, no display manager required. xss-lock is the
# listener that starts it: it watches the X screen saver and DPMS events (and
# logind suspend) and runs what comes after "--". The timer itself is the X
# screen saver, set here with "xset s 900", which is why "s on" appears instead
# of the old "s off".
#
# Not xautolock: that one is not in the Arch repositories at all, only in the
# AUR (pacman says "target not found"). xss-lock is in extra and does the same
# job here.
if command -v xss-lock >/dev/null 2>&1 && command -v xsecurelock >/dev/null 2>&1; then
	xset s on
	xset s 900 900                 # screen saver fires after 15 min idle
	xset dpms 900 900 900          # panel blanks/powers off at the same time
	xss-lock -- xsecurelock &
else
	# Nothing installed yet: do not leave the screensaver in a half state.
	xset s off
	xset s noblank
	xset -dpms
fi

# Secret service (org.freedesktop.secrets), needed by the Nextcloud client
# among others: without a keyring Nextcloud cannot request its webflow token
# and opens the browser for a new login at every start (also through the
# Nautilus extension).
command -v gnome-keyring-daemon >/dev/null 2>&1 && \
  eval "$(gnome-keyring-daemon --start --components=secrets)"

# DWM (starts these itself: dunst, picom, redshift, dwmblocks)
exec dwm
