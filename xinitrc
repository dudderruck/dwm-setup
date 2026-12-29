#!/bin/sh

userresources=$HOME/.Xresources
usermodmap=$HOME/.Xmodmap
sysresources=/etc/X11/xinit/.Xresources
sysmodmap=/etc/X11/xinit/.Xmodmap

# merge in defaults and keymaps

if [ -f $sysresources ]; then







    xrdb -merge $sysresources

fi

if [ -f $sysmodmap ]; then
    xmodmap $sysmodmap
fi

if [ -f "$userresources" ]; then







    xrdb -merge "$userresources"

fi

if [ -f "$usermodmap" ]; then
    xmodmap "$usermodmap"
fi

# start some nice programs

if [ -d /etc/X11/xinit/xinitrc.d ] ; then
 for f in /etc/X11/xinit/xinitrc.d/?*.sh ; do
  [ -x "$f" ] && . "$f"
 done
 unset f
fi

# DWM Status
#dwmstatus 2>&1 >/dev/null &
#/home/ruud/dwm-bar/dwm_bar.sh &
/usr/local/bin/dwmblocks &

# Keyboard Layout
#setxkbmap us &

# Display resolution
#xrandr --output DP-0 --auto --left-of DP-2 &
#xrandr --output Virtual-1 --mode 3840x2160 &

# Compositor
picom -f & #--legacy-backends & # legacy backends toegevoegd om rare artifacten te voorkomen?

# Wallpaper
nitrogen --restore &

# Nightlight redshift
#redshift -l 48:4 &
#redshift -P -O 3000
redshift &

# Owncloud client
#owncloud &
xset s off
xset s noblank
xset -dpms

# Powermanagement
#powerkit &

# Notifications
dunst &

#pcmanfm &
#firefox &
#element-desktop &
#telegram-desktop &
#thunderbird &
#alacritty &
pavucontrol &
flameshot &

#(sleep 5 && firefox) &

# Loop
while true; do
	dwm >/dev/null 2>&1
done

# Execute DWM
exec dwm
