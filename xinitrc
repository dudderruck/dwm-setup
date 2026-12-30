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
# Achtergrond: feh leest het pad uit ~/.config/wallpaper (één regel).
# Zonder die regel of zonder bestand wordt er niets gezet en blijft de
# achtergrond zwart; zie INSTALL.md stap 10.
wallpaper=$(cat ~/.config/wallpaper 2>/dev/null)
# Twee schermen van 3840x2160 naast elkaar (totaal 7680x2160): zonder
# --no-xinerama vult feh elk scherm apart, met die vlag wordt één beeld over
# alle 7680 px uitgerekt en ziet een 3840x2160 foto er wazig/uitgerekt uit.
[ -f "$wallpaper" ] && feh --bg-fill "$wallpaper" &
flameshot &
pavucontrol &

# Screensaver/DPMS uit (op desktop; op laptop eventueel weglaten)
xset s off
xset s noblank
xset -dpms

# Secret service (org.freedesktop.secrets) voor o.a. de Nextcloud-client:
# zonder keyring kan Nextcloud zijn webflow-token niet opvragen en opent bij
# elke start (ook via de Nautilus-extensie) de browser voor een nieuwe login.
command -v gnome-keyring-daemon >/dev/null 2>&1 && \
  eval "$(gnome-keyring-daemon --start --components=secrets)"

# DWM (start zelf: dunst, picom, redshift, dwmblocks)
exec dwm
