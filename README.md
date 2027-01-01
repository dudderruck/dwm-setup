# dwm-setup

Personal dwm desktop setup (Arch), under version control so that changes stay
traceable.

![Empty desktop with the full statusbar](docs/screenshot.png)

Empty workspace, so the bar is the only thing on screen: tag labels, layout
symbol, then the blocks — CPU package temperature, per-core braille bars, two
disks, package updates, weather ×2, volume, clock. The image was made on a
throwaway X server (`Xephyr` inside `Xvfb`, no windows, no personal data), not
from a working desktop.

Wallpaper: [arch_nz by RoboticOverlords](https://roboticoverlords.org/wallpapers/),
CC0.

## Contents

| Directory/file | Description |
|---|---|
| `dwm/` | dwm-flexipatch 6.8. Patches are toggled in `patches.def.h`; currently on: vanitygaps, rotatestack, cool_autostart, seamless restart, selfrestart, pertag, movestack, cfacts, renamed scratchpads, noborder, warp, tile + monocle layout (plus the bar bits ltsymbol/status/tags/wintitle). Own settings in `config.h`. Installed to `/usr/local/bin/dwm`. |
| `dmenu/` | Stock dmenu, installed to `/usr/local/bin/dmenu`. Menu through `MOD+p`. |
| `dwmblocks/` | Active statusbar (`/usr/local/bin/dwmblocks`). The block list is `blocks.h` (temperature, CPU bars, battery, network, disk ×2, updates, weather ×2, volume, clock) and is **tracked in this repo**, unlike upstream dwmblocks which gitignores it; `blocks.def.h` is kept identical so a fresh clone builds the same bar. After editing it: rebuild, `sudo make install`, then restart dwmblocks (see `INSTALL.md` step 7b). |
| `dwmblockscripts/` | The scripts dwmblocks calls: active are `sb-temp`, `sb-cpubars`, `sb-battery`, `sb-net`, `sb-disk`, `sb-disk-root`, `pacupdate`, `sb-weather`, `sb-volume`. `sb-clock`, `sb-forecast*` and `buienradar` are kept but not referenced by `blocks.h`. |
| `config/` | Hardware-agnostic configuration: `common.sh` (defaults) + `hosts/<hostname>` (per machine: sensor, weather locations). Scripts fall away neatly when hardware or tooling is missing. |
| `dwmscripts/` | Other scripts (`setup-host.sh` detects the machine and writes both config files, `screenshot.sh`, `cheatsheet-wallpaper.sh`, `blank-guard.sh` keeps the panel lit during fullscreen video, `screensaver-service.py` owns org.freedesktop.ScreenSaver so browsers can inhibit, `idle-hint.sh` tells logind the session is idle so the machine suspends on its own). |
| `tests/` | `fswin.c`, a window that asks dwm to fullscreen it the way a browser does — used to test `blank-guard.sh`. |
| `xinitrc` | Copy for `~/.xinitrc`: only one-off items (feh for the wallpaper, flameshot, the 15-minute idle lock through xss-lock + xsecurelock) and `exec dwm`. Services (dunst, picom, redshift, dwmblocks) start through `autostart[]` in `dwm/config.h`. |
| `alacritty/` | `laptop.toml` for `~/.config/alacritty/alacritty.toml` on the laptop only: terminal font 9 pt instead of the 12.5 default, with the measured pixel heights per size. The other two machines keep the alacritty default. |
| `xorg/` | `40-touchpad.conf`: tap-to-click, right button in the pad corner (areas) and classical scrolling for laptops, copied to `/etc/X11/xorg.conf.d/` (see `INSTALL.md` step 8b). `Xresources`: Xft settings for a machine whose display reports a wrong dpi, which makes every font tiny (step 4c). |
| `docs/` | Screenshots used by this README. |
| `systemd/` | `logind-idle-suspend.conf` for `/etc/systemd/logind.conf.d/60-idle-suspend.conf`: `IdleAction=suspend`. logind does the actual sleeping; `dwmscripts/idle-hint.sh` supplies the idle hint that a dwm session never sends (step 10d). |
| `fonts/` | `material-design-icons-extended.ttf` (needed for the bar icons) and `braille-maten.py`/`.png`, the measurement sheet used to pick the braille font size. |

## Main keys

- `MOD+p` — dmenu
- `MOD+s` / `MOD+grave` — scratchpad terminal (alacritty); `MOD+Ctrl+s` unhides all windows
- `MOD+Shift+Return` — alacritty (terminal)
- Brightness (laptop) — the F2/F3 legends, through `brightnessctl` with an
  `xbacklight` fallback. Whether those keys send anything without Fn depends on
  the Fn Lock (Fn+Esc); `INSTALL.md` step 8b has the `xev`/`evtest` route, and
  step 8c lists all laptop steps in one ordered run.
- Volume — `MOD+Alt+↑` / `↓` / `m` (pactl). There is no OSD popup: the volume
  sits permanently at the right of the bar (`sb-volume`), and the keys nudge
  dwmblocks with `pkill -RTMIN+10 dwmblocks` so it updates instantly. The blue
  F8–F11 functions of the Kinesis Freestyle2 produce no keysym under Linux
  (hid-generic does not interpret that HID interface), which is why volume got a
  normal combination; the XF86 rules remain for an ordinary keyboard.
- `MOD+Shift+j/k` — movestack (focus stays, stack rotates); `MOD4Mask+j/k` — rotatestack
- `MOD+Shift+h/l/o` — cfact larger/smaller/reset
- `MOD+b` — bar on/off, `MOD+Shift+c` — close window, `MOD+Shift+r` — dwm
  self-restart (in practice unreliable here: a new `config.h` needs `exit` plus
  a fresh `startx`), `MOD+Shift+q` — quit dwm
- `MOD+Alt+u/i/o/6-9` — gap control (vanitygaps), with `Shift` for the opposite
  direction; `MOD+Alt+0` toggles gaps, `MOD+Alt+Shift+0` resets to the default
  gaps. Note: `MODKEY` is already `Mod4Mask`, so an extra `Mod4Mask` in a rule
  changes nothing — that is what made the old gap bindings collide with tags
  6–9/0
- `MOD+Shift+s` — togglesticky (no screenshot key; flameshot runs from
  `~/.xinitrc`, and `dwmscripts/screenshot.sh` is there for a manual run)
- Every tag remembers its own layout/scratchpad state (pertag)

## Moving to other hardware

Every block script falls away neatly (prints nothing) when the hardware or
tooling is missing: `sb-temp` detects the CPU sensor automatically (preference
through `TEMP_SENSOR`), `sb-battery` shows nothing on a desktop, `sb-weather 1/2`
show nothing when `WEATHER_LOC1/2` is empty, `pacupdate` falls away outside Arch.

Per machine there is one file `config/hosts/<hostname>` (see
`config/hosts/VOORBEELD`) with the sensor preference and the weather
locations. Everything else is in `config/common.sh`. `TEMP_SENSOR` must hold
the full chip name as `sensors` prints it (`k10temp-pci-00c3`,
`coretemp-isa-0000`); a short name matches no chip and falls back to automatic
detection. The block shows one number — the package temperature (`Tctl`/`Tccd1`
on AMD, `Package id 0` on Intel), not the per-core lines.

That file says *what* a block measures, never *which* blocks exist — the bar
shows exactly what is listed in `dwmblocks/blocks.h`. On a laptop the battery
line is already in there, so the percentage appears by itself once dwmblocks
was built from that file.

## Installation

The full guide for a clean Arch install is in
[`INSTALL.md`](INSTALL.md): step by step, with every command starting in `~/`
so there is no doubt about paths. Here the short version (assumption: you are
in `~/dwm-setup`):

```sh
# dwm
cd ~/dwm-setup/dwm && sudo make install

# dmenu
cd ~/dwm-setup/dmenu && sudo make install

# dwmblocks + scripts + config (scripts expect /opt/dwmblocks/)
cd ~/dwm-setup/dwmblocks && make clean && make && sudo make install
sudo mkdir -p /opt/dwmblocks
sudo cp ~/dwm-setup/dwmblockscripts/* /opt/dwmblocks/
sudo cp -r ~/dwm-setup/config /opt/dwmblocks/config
sudo chmod 755 /opt/dwmblocks/sb-* /opt/dwmblocks/pacupdate /opt/dwmblocks/buienradar

# xinitrc
cd ~/dwm-setup && cp xinitrc ~/.xinitrc && chmod +x ~/.xinitrc
```

On a new machine: after `git clone`, first copy and edit
`~/dwm-setup/config/hosts/VOORBEELD` to
`~/dwm-setup/config/hosts/$(hostname)`, then install as above.

## Synchronisation

This repo is the source. The directories `~/dwm`, `~/dwmblocks` and
`~/dwmblockscripts` that once came from it are no longer current: what counts
is in `~/dwm-setup/`, and the running copies are in `/usr/local/bin/`
(binaries) and `/opt/dwmblocks/` (scripts + config). After a change in
`~/dwm-setup/`, copy or install that file again, otherwise nothing changes.
