#!/bin/sh
#
# xinitrc voor deze setup — kopieer naar ~/.xinitrc
#
# Langlopende services (dunst, picom, redshift, dwmblocks) starten voortaan
# via de autostart[]-lijst in dwm/config.h (cool_autostart-patch): dwm houdt
# ze live en start ze automatisch opnieuw. Hier staan alleen de eenmalige
# dingen. Geen while-lus meer: MOD+Shift+q sluit dwm netjes af.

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

# Eenmalige spullen (geen herstart bij afsluiten)
nitrogen --restore &
flameshot &
pavucontrol &

# Screensaver/DPMS uit (op desktop; op laptop eventueel weglaten)
xset s off
xset s noblank
xset -dpms

# DWM (start zelf: dunst, picom, redshift, dwmblocks)
exec dwm
