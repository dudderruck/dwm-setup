# Installation on a clean Arch install

Step-by-step guide. Every command starts explicitly in `~/`, so you can copy
them one by one without having to remember which directory you are in.

**Two locations, do not mix them up:**

| what | where | who owns it |
|---|---|---|
| the source code / working copy (this repo) | `~/dwm-setup/` | you, with `git` |
| the installed binaries | `/usr/local/bin/` | `sudo` |
| the statusbar scripts and their config | `/opt/dwmblocks/` | `sudo` |
| cache written by the scripts | `~/.cache/dwmblocks/` | you (via `XDG_CACHE_HOME`) |

The scripts in `~/dwm-setup/dwmblockscripts/` are the **source**; dwmblocks
always calls the copy in `/opt/dwmblocks/`. After changing something in `~/`,
copy it to `/opt/dwmblocks/` again, otherwise nothing appears to change.

The repo may live anywhere, but every command below assumes `~/dwm-setup`. If
it is somewhere else, create a single symlink:

```sh
ln -s ~/Somewhere/Else/dwm-setup ~/dwm-setup
```

On this machine that has already been done: `~/dwm-setup` is such a symlink to
`~/Documents/Strata/Workspace/dwm-setup`.

---

## 0. Starting point

You have a baseline Arch (after `archinstall` or a manual install) with a user
account, and `sudo` works. X is not installed yet. There is no display
manager; this setup starts through `xinit` (`startx`).

## 1. Packages

```sh
cd ~/
sudo pacman -S --needed base-devel libx11 libxinerama libxft fontconfig \
    xorg-xinit xorg-server xorg-xrandr xorg-xset xorg-xrdb \
    alacritty feh flameshot pavucontrol \
    dunst picom redshift networkmanager \
    noto-fonts noto-fonts-emoji adwaita-fonts \
    curl jq lm_sensors pacman-contrib upower \
    pipewire wireplumber
```

Why the less obvious ones:

- `adwaita-fonts` — provides `Adwaita Mono`, **required**: the CPU block draws
  braille glyphs (U+2800–U+28FF) and `monospace` (Noto Sans Mono) does not
  have them.
- `noto-fonts` — the actual bar font (`fonts[0]`).
- `pacman-contrib` — `checkupdates` for the update block.
- `lm_sensors` — `sensors` for the temperature block.
- `pipewire`/`wireplumber` + `pavucontrol` — `pactl` drives the volume keys and
  the volume block.
- `feh` — sets the wallpaper from `~/.xinitrc`. Deliberately not `nitrogen`: that
  one is **not** in the Arch repositories (only AUR), so `pacman -S nitrogen`
  fails with `target not found` on a clean system.
- Material Design Icons is **not** a package here; the font is in the repo
  (step 4).

## 2. Fetch the repo into `~`

```sh
cd ~/
git clone https://github.com/dudderruck/dwm-setup.git dwm-setup
cd ~/dwm-setup
```

Everything below happens inside `~/dwm-setup`.

## 3. Create the per-machine config (before installing)

```sh
cd ~/dwm-setup
cp config/hosts/VOORBEELD "config/hosts/$(hostname)"
$EDITOR "config/hosts/$(hostname)"
```

`config/hosts/<hostname>` must be named exactly like the output of `hostname`,
otherwise everything falls back to `config/common.sh`. That file holds
`TEMP_SENSOR`, `WEER_LOC1`, `WEER_LOC2`, `BUIEN_LAT`, `BUIEN_LON`. Sensor names
are listed by:

```sh
cd ~/dwm-setup
sensors | grep -E "^[a-z0-9]+-"
```

## 4. Font for the bar icons

```sh
cd ~/dwm-setup
mkdir -p ~/.local/share/fonts
cp fonts/material-design-icons-extended.ttf ~/.local/share/fonts/
fc-cache -f
fc-list | grep -i "material design"
```

Without this font the `󰔏` icons in `dwmblocks/blocks.h` become empty boxes
(tofu).

### 4b. Size of the braille cell (chosen: 14 pt)

The bar height follows `fonts[0]` (`monospace:size=10`), so the braille font in
`fonts[]` does not make the bar taller: on this machine the bar is 33 px.
Measured with `~/dwm-setup/fonts/braille-maten.py`: at 14 pt a braille cell
fills the bar exactly (ink up to y=31); 15 pt touches the edge and 16 pt and
larger is clipped both at the top and at the bottom. That is why `dwm/config.h`
says `"Adwaita Mono:size=14"`. On a display with different dpi (check with
`xdpyinfo | grep density`) you are better off measuring again and picking a
smaller size.

## 5. Build and install dmenu

```sh
cd ~/dwm-setup/dmenu
make clean && make
sudo make install
```

Ends up in `/usr/local/bin/dmenu` (`MOD+p`).

## 6. Build and install dwm

```sh
cd ~/dwm-setup/dwm
make clean && make
sudo make install
```

Ends up in `/usr/local/bin/dwm`. Turning patches on/off is in
`~/dwm-setup/dwm/patches.def.h`; your own settings (keys, colours, fonts,
`autostart[]`) are in `~/dwm-setup/dwm/config.h`.

Note: `config.h` is **not** `config.def.h`. The install copies the binary built
from `~/dwm-setup/dwm/dwm`; a binary you built by hand somewhere in `~` does
nothing.

## 7. dwmblocks + scripts + config

```sh
cd ~/dwm-setup/dwmblocks
make clean && make
sudo make install

sudo mkdir -p /opt/dwmblocks
sudo cp ~/dwm-setup/dwmblockscripts/* /opt/dwmblocks/
sudo cp -r ~/dwm-setup/config /opt/dwmblocks/config
sudo chmod 755 /opt/dwmblocks/sb-* /opt/dwmblocks/pacupdate /opt/dwmblocks/buienradar
```

That `chmod 755` is not a formality: permission `711` makes a shell script
unexecutable for you (`rc=126`), and then a block silently disappears from the
bar.

Check every block directly, before you start X:

```sh
cd ~/
for s in /opt/dwmblocks/sb-temp /opt/dwmblocks/sb-cpubars /opt/dwmblocks/sb-battery \
         /opt/dwmblocks/sb-disk-root /opt/dwmblocks/sb-disk /opt/dwmblocks/pacupdate \
         "/opt/dwmblocks/sb-weather 1" "/opt/dwmblocks/sb-weather 2" \
         /opt/dwmblocks/sb-volume; do
  printf "%-34s -> " "$s"; sh -c "$s"; echo "rc=$?"
done
```

A block is allowed to be empty (no battery, no `WEER_LOC2`), but it must not
print an error.

## 8. `~/.xinitrc`

```sh
cd ~/dwm-setup
cp xinitrc ~/.xinitrc
chmod +x ~/.xinitrc
```

This `xinitrc` only does one-off things (feh for the wallpaper, flameshot,
pavucontrol, xset) and `exec dwm`. Long-running services — `dunst`, `picom -f`, `redshift`,
`dwmblocks` — start through `autostart[]` in `~/dwm-setup/dwm/config.h`, so dwm
keeps them alive and restarts them. So do **not** put them in `~/.xinitrc` as
well, or they will run twice.

## 9. First start

```sh
cd ~/
startx
```

Check in the bar: temperature, the two braille cells (CPU per core), possibly
the battery, two disk fields, number of updates, two weather icons, volume,
clock.

## 10. Background

```sh
cd ~/
mkdir -p ~/Wallpapers
# copy or download an image, then pick the one to use:
cp ~/Downloads/image.png ~/Wallpapers/
feh --no-xinerama --bg-fill ~/Wallpapers/image.png   # visible right away
echo ~/Wallpapers/image.png > ~/.config/wallpaper    # for every start
```

`~/.xinitrc` reads that one line from `~/.config/wallpaper` and runs the same
`feh` command, so save it before the first restart. Without that file the
background simply stays black — nothing errors. `--no-xinerama` draws one image
across the whole desktop instead of one copy per screen; for a repeated small
pattern use `--bg-tile`, for stretching `--bg-scale`.

## 11. Updating after a change

```sh
# just a status script (fastest)
cd ~/dwm-setup
sudo cp dwmblockscripts/sb-volume /opt/dwmblocks/sb-volume
sudo chmod 755 /opt/dwmblocks/sb-volume

# config of the scripts (host settings)
cd ~/dwm-setup
sudo cp -r config /opt/dwmblocks/

# dwm or dwmblocks themselves
cd ~/dwm-setup/dwm && sudo make install        # dwm
cd ~/dwm-setup/dwmblocks && sudo make install  # dwmblocks
```

**When is restarting dwm dangerous:** `MOD+Shift+r` restarts dwm in place, but
when dwm is the client of `xinit`, quitting dwm also shuts down Xorg and every
X client goes with it. In practice `MOD+Shift+r` does not work reliably on this
machine; a new `config.h` (for example a different font size) only takes effect
after `exit` from the X session and a fresh `startx`.

## 12. Pitfalls that are already solved here (no need to rediscover them)

- **Braille font**: `fonts[]` in `~/dwm-setup/dwm/config.h` has `Adwaita Mono`
  as the third font; Xft falls back per glyph (see `drw.c`). At 14 pt the cell
  is 32 px and fits exactly in the 33 px bar. 20 pt is clipped top and bottom,
  10 pt gives unreadable dots. Compare sizes with
  `~/dwm-setup/fonts/braille-maten.py` (which writes `fonts/braille-maten.png`)
  without restarting X.
- **Cache in `~`**: all scripts write to
  `${XDG_CACHE_HOME:-$HOME/.cache}/dwmblocks/`. A relative cache name is wrong,
  because dwmblocks starts blocks with `$HOME` as working directory and then
  wrote `~/cpubarscache`.
- **`set -u` in the scripts**: an unset variable breaks a script silently at
  that line, so the host config must be loaded through
  `/opt/dwmblocks/config/host.sh`.
- **Permissions**: `755` on the scripts, not `711`.
- **`config/hosts/<hostname>`**: the name must match `hostname` exactly.
- **Modifier masks**: `MODKEY` is already `Mod4Mask`, so writing `MODKEY|Mod4Mask`
  adds nothing. Two places in `config.h` show this: the gap keys used to be
  `MOD+Mod4+…` and collided with tags 6–9/0, and the `rotatestack`/`inplacerotate`
  rules on `MOD4Mask + j/k` are identical to the `focusstack` rules on `MODKEY +
  j/k`. Check the effective combination, not the name.

## 13. Undoing everything

Everything lives in three places; clear them in reverse order:

```sh
cd ~/
sudo rm -rf /opt/dwmblocks
sudo rm -f /usr/local/bin/dwm /usr/local/bin/dwm-msg /usr/local/bin/dmenu /usr/local/bin/dwmblocks
rm -f ~/.xinitrc
rm -rf ~/.cache/dwmblocks ~/.config/wallpaper ~/.local/share/fonts/material-design-icons-extended.ttf
```
