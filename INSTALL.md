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

**The bar is a chain of four links.** A block only appears when every link is
in place; each link has its own "install" and its own restart (step 7b):

| link | file | what it decides | how a change takes effect |
|---|---|---|---|
| 1. output | `dwmblockscripts/sb-*` | what is printed (or nothing) | copy to `/opt/dwmblocks/` — picked up on the next update |
| 2. settings | `config/hosts/<hostname>` → `/opt/dwmblocks/config/` | sensor name, weather places (step 3) | copy to `/opt/dwmblocks/config/` |
| 3. block list | `dwmblocks/blocks.h` | **which** blocks exist at all | `make && sudo make install` + restart dwmblocks |
| 4. drawing | `dwm/config.h` (`fonts[]`) | whether the glyphs are visible | `sudo make install` in `dwm/` + new X session |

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
    pipewire wireplumber nano xsecurelock xss-lock xprintidle
# laptop only:
sudo pacman -S --needed brightnessctl iw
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
- `nano` — the editor used below wherever a command says `${EDITOR:-nano}`; on a
  clean system `EDITOR` is unset (see step 3).
- Material Design Icons is **not** a package here; the font is in the repo
  (step 4).
- `iw` (laptop) — `sb-net` reads the wifi SSID and link with it; without `iw` it
  falls back to `nmcli`, which needs NetworkManager.
- `xsecurelock` + `xss-lock` — the idle lock screen of step 10b: the locker and
  the thing that starts it. Both are optional; `~/.xinitrc` checks for them and
  does nothing special when they are missing. Not `xautolock`: that package is
  not in the Arch repositories (AUR only), `pacman -S xautolock` fails with
  `target not found`.
- `brightnessctl` (laptop) — writes `/sys/class/backlight`, which is what the
  brightness keys in `dwm/config.h` call. `xbacklight` is only the fallback and
  fails on most laptops.
- `xprintidle` — prints how long the X server has seen no keyboard and no mouse.
  `dwmscripts/idle-hint.sh` (step 10d) reads it to tell logind that the session
  is idle, which is what makes `IdleAction=suspend` fire at all.

## 2. Fetch the repo into `~`

```sh
cd ~/
git clone https://github.com/dudderruck/dwm-setup.git dwm-setup
cd ~/dwm-setup
```

Everything below happens inside `~/dwm-setup`.

## 3. Create the per-machine config (before installing)

Shortest route: a script that detects the machine and asks about the rest.

```sh
cd ~/dwm-setup
bash dwmscripts/setup-host.sh
```

What it asks, and what it writes, is in step 3b. Doing it by hand instead:

```sh
cd ~/dwm-setup
cp config/hosts/VOORBEELD "config/hosts/$(hostname)"
${EDITOR:-nano} "config/hosts/$(hostname)"
```

On a clean Arch `EDITOR` is usually unset. Writing plain `$EDITOR` then collapses
to the argument alone, so the shell tries to *run* the config file and reports
`config/hosts/fractal: Permission denied` (`rc=126`, the file is 644). `${EDITOR:-nano}`
falls back to nano, which is installed in step 1. To make plain `$EDITOR` work
everywhere, set it once:

```sh
echo 'export EDITOR=nano VISUAL=nano' >> ~/.bashrc
```

`config/hosts/<hostname>` must be named exactly like the output of `hostname`,
otherwise everything falls back to `config/common.sh`. That file holds
`TEMP_SENSOR`, `WEATHER_LOC1`, `WEATHER_LOC2`, `SHOWER_LAT`, `SHOWER_LON`.
Old Dutch names (`WEER_LOC1/2`, `BUIEN_LAT/LON`) still work: `config/host.sh`
maps them onto the English ones, so an existing host file needs no edit.

**Which sensor name to fill in.** List the sensors with `sensors` (run it from
anywhere, it does not depend on this repo). On this desktop that reads,
abridged:

```
gigabyte_wmi-virtual-0        <- motherboard; not the CPU
Adapter: Virtual device
temp1:        +39.0°C
temp3:        +86.0°C

acpitz-acpi-0                 <- ACPI thermal zone; rarely the CPU
Adapter: ACPI interface
temp1:        +16.8°C

k10temp-pci-00c3              <- the CPU: this name goes in TEMP_SENSOR
Adapter: PCI adapter
Tctl:         +86.6°C
Tccd1:        +86.0°C
```

The name is the line *above* `Adapter:`, used in full — so the file becomes:

```sh
# config/hosts/fractal
TEMP_SENSOR="k10temp-pci-00c3"
WEATHER_LOC1="Burum"
WEATHER_LOC2="Pecs"
```

**An Intel laptop, for example an HP EliteBook.** There the same command
usually starts like this:

```
coretemp-isa-0000             <- the CPU: this name goes in TEMP_SENSOR
Adapter: ISA adapter
Package id 0:  +54.0°C        <- what the block shows
Core 0:        +53.0°C        <- per core, deliberately ignored
Core 1:        +52.0°C
Core 2:        +51.0°C
Core 3:        +50.0°C

acpitz-acpi-0                 <- ACPI thermal zone; often a nonsense value
Adapter: ACPI interface
temp1:         +27.0°C
```

```sh
# config/hosts/<hostname> on such a laptop
TEMP_SENSOR="coretemp-isa-0000"
WEATHER_LOC1="Delft"
WEATHER_LOC2=""
```

The block shows one number, the **package** temperature (`Package id 0`), not
the per-core lines: one value fits the bar, and on a laptop the package value
is what the fan policy reacts to anyway. A few EliteBooks have no `coretemp`
at all and only show `acpitz-acpi-0`; then leave `TEMP_SENSOR` empty and accept
that the value is an ACPI zone.

Use the whole chip name, not the family name (`coretemp-isa-0000`, not
`coretemp`). Measured on this desktop, with the current `sb-temp`:

| `TEMP_SENSOR` | block shows | |
|---|---|---|
| `k10temp-pci-00c3` | `+88.5°C` | correct: the CPU |
| `""` (empty) | `+88.5°C` | auto-detect: first of Tccd1 / Tctl / Tdie / Package id 0 |
| `k10temp` (too short) | `+88.5°C` | no chip match, falls back to auto-detect |

The short name is harmless here because auto-detect happens to find the right
label; on a machine where the motherboard also has a `Tctl`-like label it can
pick the wrong chip. Check it once before continuing, and compare the number
with the `Package id 0`/`Tctl`/`Tdie` line from `sensors`:

```sh
sh /opt/dwmblocks/sb-temp
```

**What step 3 is not.** It does not decide which blocks appear in the bar. It
only fills in *what a block should measure*. A wrong `TEMP_SENSOR` does not
empty the temperature block, it quietly shows another sensor (see the table
above); a machine with no usable sensor at all prints nothing. The battery block
needs nothing here at all, it works on any laptop as soon as it is listed in
`blocks.h` (step 7b).

## 3b. `dwmscripts/setup-host.sh` — detection plus questions

This script writes the two files that decide what the bar shows and what it
measures, so it is the "fill everything in for me" route:

```sh
cd ~/dwm-setup
bash dwmscripts/setup-host.sh          # asks, then writes
bash dwmscripts/setup-host.sh --yes    # accepts every detection, no questions
```

First it prints what it found — the chips `sensors` reports, whether a `BAT*`
exists, the `en*`/`wl*` interfaces, and `nproc` — and then asks one question per
value, always showing the detection as the default, so Enter is usually right:

| Question | Default comes from |
|---|---|
| temperature sensor | the chip whose output contains `Package id`, `Tctl` or `Tccd1`, not simply the first chip (`acpitz` is a motherboard zone and would otherwise win) |
| ethernet / wifi interface | the first `en*` / `wl*` in `/sys/class/net`; an empty answer disables that kind |
| braille load threshold | 25, or 15 when there are 8 threads or fewer (one braille cell holds 8 dots) |
| two weather locations | `Burum` and empty; an empty name drops that block |
| battery, network blocks | not asked at all when no battery or no interface was found |
| one `y/N` per bar item | every block in `dwmblocks/blocks.def.h` is offered once |

What it writes:

- `config/hosts/<hostname>` — `TEMP_SENSOR`, `WEATHER_LOC1/2`, `NET_ETH`,
  `NET_WLAN`, `CPU_THRESHOLD`, with the detected thread count as a comment.
- `dwmblocks/blocks.h` — only the blocks you said yes to. The lines are copied
  **verbatim** from `blocks.def.h`, so icon, interval and signal number cannot
  drift away from the reference file; if a key is missing there the script says
  so instead of inventing a line.

Both files are copied to `<name>.bak` first, and the script installs nothing:
after it, the normal steps still apply (`sudo cp -r config /opt/dwmblocks/config`
in step 7, `make && sudo make install` for dwmblocks in step 7b). .bak` files are gitignored. Run it with
`bash`, not `sh`: it uses `local` in functions and a `case` loop for the yes/no
answers.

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

The bar height follows `fonts[0]`, so the other fonts in `fonts[]` do not make
the bar taller — they only have to fit inside it. Points are not pixels: Xft
multiplies by the dpi of that X server (`xdpyinfo | grep density`), so the same
name gives a different bar on two machines. Measured with
`fonts/font-metrics.c`, which prints what Xft itself sees:

```sh
cc $(pkg-config --cflags freetype2) -o /tmp/fm fonts/font-metrics.c -lX11 -lXft
DISPLAY=:0 /tmp/fm "monospace:size=12" "Material Design Icons:size=13" "Adwaita Mono:size=14"
```

                          desktop (162 dpi)     laptop (96 dpi)
`monospace:size=12`       height 37 → bar 39    height 22 → bar 24
`Adwaita Mono:size=14`    height 39             height 23
`MDI:size=13`             height 29             height 17

`dwm/config.h` therefore uses `monospace:size=12` first (readable bar text on a
1920-wide laptop panel without a separate dpi setting) and keeps the braille
font at 14 pt: 39 ≤ 39 on the desktop and 23 ≤ 24 on the laptop. Going one
point higher on the braille font clips its top and bottom on both machines —
on this desktop that was the 33 px bar with a 32 px cell. To see the sizes side
by side visually instead of as numbers, run `fonts/braille-maten.py`.

### 4c. Everything is tiny on this machine: Xft.dpi (steam-machine: 96)

The font sizes in `config.h` are points, and points are converted to pixels with
the dpi the X server computes from the modeline and the physical size the display
reports. That goes wrong on panels with an unreliable EDID: the steam-machine
claims 1920x1080 over 1250x686 mm, which is 39 dpi, so `monospace:size=12` is
9 px tall and the whole bar is 11 px. Measured there with `fonts/font-metrics.c`:

```
monospace:size=12      height 9   (39 dpi)      height 22  (96 dpi, after the fix)
```

The fix is one line in `~/.Xresources`, not a bigger font in `config.h` (that
file is shared with the desktop and the laptop, and doubling it there would make
those bars absurd). Copy `xorg/Xresources` to `~/.Xresources`, keep `Xft.dpi`
between 96 and 144 for a panel you sit a metre away from, and restart X — the
`~/.xinitrc` in this repo merges that file when it exists. Two gotchas: comments
in that file must start with `!` (xrdb runs it through cpp), and dwm reads the
resources when it starts, so restarting only `dwmblocks` is not enough.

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
         /opt/dwmblocks/sb-net /opt/dwmblocks/sb-volume; do
  printf "%-34s -> " "$s"; sh -c "$s"; echo "rc=$?"
done
```

A block is allowed to be empty (no battery, no `WEATHER_LOC2`), but it must not
print an error.

## 7b. Which blocks appear: `dwmblocks/blocks.h`

The loop above proves the *scripts* work. What ends up in the bar is decided by
one other file, `~/dwm-setup/dwmblocks/blocks.h`, and that list is **compiled
into the dwmblocks binary**:

```c
/*Icon*/      /*Command*/                   /*Interval*/ /*Signal*/
{"󰔏 ", "/opt/dwmblocks/sb-temp",           30,          0},
{"",     "/opt/dwmblocks/sb-battery",      60,          0},
```

- a line that is missing or commented out ⇒ no block, however good the script is;
- a line with an empty icon `""` ⇒ the script prints its own icon (battery,
  weather, volume do that);
- `Signal` 10 means the block is also redrawn on `SIGRTMIN+10`, which the volume
  keys send;
- `Interval` is in seconds, `0` = only on a signal.

On a laptop the battery line is already there, so after this step the bar shows
`󰁹88%` without any further change. To add something else (memory, for example),
copy a line and edit it:

```sh
${EDITOR:-nano} ~/dwm-setup/dwmblocks/blocks.h
```

Step 3b can also write this file: `bash dwmscripts/setup-host.sh` asks one `y/N`
question per block and rebuilds `blocks.h` from the lines you kept. The order is
always the order in `blocks.def.h`; to reorder blocks, edit the file by hand.

Then the three steps that always belong together:

```sh
cd ~/dwm-setup/dwmblocks
make clean && make
sudo make install
pkill -x dwmblocks && dwmblocks &      # inside the X session
```

`pkill` alone leaves the bar empty: the `autostart[]` list in `dwm/config.h`
starts dwmblocks **once** when dwm starts and never respawns it. So either start
it again by hand from a terminal inside the session (as above), or log out
(`exit`) and `startx`. The same applies to `dunst` and `picom`.

> There is also a `blocks.def.h` with the same content. The Makefile copies it
> to `blocks.h` only when `blocks.h` is missing. Edit `blocks.h`; upstream
> ignores that file, so this repo now tracks it on purpose — if you see the
> stock three-block list (memory, updates, date) after a fresh clone, you are
> building from an old checkout.

### `sb-net`: one glyph per connection

The network block prints **one indicator per connection the machine actually
has**, so its width stays small everywhere:

```
󰈀 1G       wired, link speed from /sys/class/net/<eth>/speed
󰢿         mobile broadband, up and registered (wwan0, wwp…, ppp…)
󰖩         wifi associated — no name, that is the point
󰖪         nothing connected
```

The desktop shows `󰈀 1G`, the steam-machine the same, the laptop `󰖩` (its
`wwan0` exists but is down, so nothing extra appears). An interface kind that
does not exist on a machine prints nothing at all, which is why the same script
fits all three.

The wifi **name** is off by default: SSIDs such as `Burum Internationaal` take
about 20 characters of the bar at every 30-second refresh. To have it back:

```sh
# in config/hosts/<node>, then copy config to /opt/dwmblocks/config again
NET_KEEP_SSID="1"
```

To force an interface name instead of letting the script guess it (a modem that
comes up as something unusual, or a second card):

```sh
NET_ETH="eno1"
NET_WWAN="wwan0"
NET_WWAN=""       # set-but-empty: no mobile indicator on this machine
```

## 8. `~/.xinitrc`

```sh
cd ~/dwm-setup
cp xinitrc ~/.xinitrc
chmod +x ~/.xinitrc
```

This `xinitrc` only does one-off things (feh for the wallpaper, flameshot,
xset) and `exec dwm`; `pavucontrol` is not started by anything, it is an
on-demand mixer. Long-running services — `dunst`, `picom -f`, `redshift`,
`dwmblocks` — start through `autostart[]` in `~/dwm-setup/dwm/config.h`. So do
**not** put them in `~/.xinitrc` as well, or they will run twice.

`autostart[]` runs once, when dwm starts; dwm does not watch these processes and
does not restart them. Killing dwmblocks leaves the bar empty until you start it
again or begin a new session.

## 8b. Laptop only: tap-to-click and the top-row keys

Neither of these is a dwm setting. The touchpad belongs to the X input driver,
the top-row keys to the firmware plus a keybinding. Step 8c collects everything
a laptop needs in one ordered list, including these two.

**The per-machine file.** The repo ships a filled-in example for this laptop as
`config/hosts/elitebook`. Rename it to what `uname -n` prints (that is the only
name `config/host.sh` looks for). `dwmscripts/setup-host.sh` from step 3b writes
that file under the right name itself, which is the easier route; the manual
version is:

```sh
cd ~/dwm-setup/config/hosts
mv elitebook "$(uname -n)"
```

`uname -n` and not `hostname`: the latter is an inetutils binary and a minimal
install does not always have it (the steam-machine has no `hostname`, which made
this script write to a directory name once).

What is already set there, and why:

| Variable | Value on the x360 1040 G8 | Reason |
|---|---|---|
| `TEMP_SENSOR` | `coretemp-isa-0000` | Tiger Lake reports through coretemp; the block shows `Package id 0` |
| `WEATHER_LOC1/2` | one location, second empty | keeps the bar short on a 1920-wide panel |
| `NET_ETH` | `""` (off) | this model has no ethernet connector, so do not search for one |
| `NET_WLAN` | `wlan0` | Intel AX201 under iwlwifi |
| `CPU_THRESHOLD` | `15` | 4 cores / 8 threads fit one braille cell; laptops light few cores at a time |

After changing it: `sudo cp -r ~/dwm-setup/config /opt/dwmblocks/config` and
`pkill -SIGRTMIN+1 dwmblocks`-style refresh is not needed for these, the next
block run picks them up (temperature within 30 s, network within 30 s).

**Tap-to-click.** Copy the file from the repo and restart X:

```sh
sudo cp ~/dwm-setup/xorg/40-touchpad.conf /etc/X11/xorg.conf.d/40-touchpad.conf
```

An `xorg.conf.d` file is only read when the server starts, so log out of X
completely and start it again. Check afterwards:

```sh
xinput list                                    # the touchpad must be listed
xinput list-props <touchpad-id> | grep -i tap   # "Tapping Default:  1" = on
```

**Right button on the touchpad.** The file uses `ClickMethod "areas"`: the pad
gets software button areas, so pressing the bottom-right corner is the right
button and a two-finger tap anywhere is the right button as well. The other
value, `"clickfinger"`, derives the button from the finger count (one/two/three)
and has no areas at all — pressing the corner then does nothing, which looks
exactly like a broken right button. To switch without editing the file:

```sh
xinput list-props <id> | grep -i "click method"   # note the property number
xinput set-prop <id> <nr> 0 1                     # clickfinger; 1 0 = areas
```

`xinput list-props <id> | grep -i "Click Method Enabled"` then shows the pair
that is live.

If `xinput list` does not show a touchpad at all, the kernel is not seeing the
device and no X setting will help; on a recent laptop that usually means the
I2C digitiser driver is not loaded, which `dmesg | grep -iE "i2c|touch"` shows.

**Top-row keys (brightness, volume, mute).** First find out whether the key
reaches X at all, because that decides where the fix belongs:

```sh
xev | grep -A1 KeyPress     # press the key in the xev window
```

- A keysym appears, e.g. `MonBrightnessUp`: the key works and only the binding
  was missing. `dwm/config.h` now binds `MonBrightnessUp`/`MonBrightnessDown` to
  `brightnessctl`, so install that and rebuild dwm:

  ```sh
  sudo pacman -S --needed brightnessctl
  cd ~/dwm-setup/dwm && make && sudo make install
  ```

  Then check that the backlight is reachable at all: `ls /sys/class/backlight/`
  and `brightnessctl info`. An empty `/sys/class/backlight/` means the firmware
  does not hand the backlight to the kernel, and `xbacklight` will fail too; on
  Intel that is what the `acpi_backlight=native` (or `=vendor`) boot parameter
  is for.
- Nothing at all in `xev`: the key never reaches X. Try the Fn Lock first (Fn+Esc
  on HP): the x360 G8 defaults its top row to F1–F12, so brightness and volume
  need Fn unless that lock is on. If Fn plus the key still gives nothing, look
  one layer down with `sudo evtest` and pick the keyboard device. An event in
  `evtest` but not in `xev` means X is not mapping it; no event in `evtest`
  either means the ACPI/firmware side, which is a kernel question and not
  something dwm can fix.

## 8c. Laptop only: the steps in one run, in order

Steps 0–9 are machine-independent and proven on a desktop. On a laptop these
five extra things come on top, and the order matters because later checks depend
on earlier ones. For the HP EliteBook x360 1040 G8 they are:

1. **Packages** (step 1, laptop additions):

   ```sh
   sudo pacman -S --needed brightnessctl iw
   ```

   `iw` lets `sb-net` read the wifi SSID; without it it falls back to `nmcli`.
   `brightnessctl` is for the top-row keys.

2. **The per-machine file** — let the script detect the laptop instead of
   renaming the shipped example:

   ```sh
   cd ~/dwm-setup
   bash dwmscripts/setup-host.sh
   sudo cp -r ~/dwm-setup/config /opt/dwmblocks/config
   ```

   It finds `coretemp-isa-0000` for the temperature (it prefers the chip with
   `Package id`/`Tctl`/`Tccd1`, so it does not pick `acpitz`, which is a
   motherboard zone on this machine), leaves ethernet off because this model has
   no connector, takes `wlan0` for wifi, and defaults the braille threshold to 15
   because 8 threads fit one braille cell. It then asks one `y/N` per bar item:
   answer `y` to battery and network, and think twice about the second weather
   location on a 1920-wide panel.

3. **Build dwmblocks from this repo** (step 7/7b). Do not build from a copy in
   `~`; that is where the `termhandler` error comes from (step 13):

   ```sh
   cd ~/dwm-setup/dwmblocks
   make clean && make
   sudo make install
   ```

   Then check the two blocks that are new on a laptop, from a terminal:

   ```sh
   sh /opt/dwmblocks/sb-battery     # e.g. 󰁹88%, empty means no BAT* found
   sh /opt/dwmblocks/sb-net         # e.g. 󰈀 1G 󰢿 󰖩 — one glyph per link
   ```

4. **Touchpad** (step 8b): copy `xorg/40-touchpad.conf` into `/etc/X11/xorg.conf.d/`
   and restart X. This must happen before judging the bar, because a missing
   touchpad is a kernel/driver problem while tapping is only an X setting.

5. **Top-row keys** (step 8b): `xev | grep -A1 KeyPress` first. If a keysym
   appears, the new bindings in `dwm/config.h` need a dwm rebuild; if nothing
   appears, try Fn Lock (Fn+Esc) before touching kernel boot parameters.

After those five: `startx`, and the bar should show battery, network, the single
weather location, and one braille cell for the CPU. If the braille cell stays
empty under load, lower `CPU_THRESHOLD` in `config/hosts/<hostname>` and copy the
config to `/opt/dwmblocks/config` again — that file is read by the script from
`/opt`, not from the repo.

### Terminal font size (laptop)

Alacritty takes its font size in points, and points are scaled by the DPI the X
server reports, so one setting does not fit all three screens. The repo ships
`alacritty/laptop.toml` for the laptop only:

```sh
mkdir -p ~/.config/alacritty
cp ~/dwm-setup/alacritty/laptop.toml ~/.config/alacritty/alacritty.toml
```

Line heights of `monospace` measured on the laptop (96 dpi there), with
`fonts/font-metrics.c`:

```
size 12.5 (alacritty default)  23 px      size 9    16 px
size 10                        18 px      size 8    15 px
```

The file sets `size = 9`, about 30 percent smaller than the default. The desktop
(162 dpi) and the steam-machine (39 dpi panel, `Xft.dpi: 96`) deliberately have
no such file and keep the default. Two details worth knowing: alacritty reads
the config at startup, so an open window keeps its old size; and in 0.17
`offset` must be a key inside `[font]`, a separate `[offset]` section is parsed
but ignored with `Unused config key: offset`.

## 9. First start

```sh
cd ~/
startx
```

Check in the bar: temperature, the two braille cells (CPU per core), possibly
the battery, two disk fields, number of updates, two weather icons, volume,
clock — each with its icon. On a laptop the battery block (`󰁹88%`) must be there
without any extra configuration; if it is not, the installed dwmblocks was not
built from the current `blocks.h` (step 7b). If the icons are missing but the
numbers are there, that is the font, not the script (step 4 and step 12).

### 9b. Reading the core block

`sb-cpubars` reads `/proc/stat`, so `sensors` and `TEMP_SENSOR` play no role
here; the number of lit dots follows the number of **logical** cores:

```sh
nproc        # this desktop: 16 -> two braille cells
             # a quad-core EliteBook with hyperthreading: 8 -> one cell
             # a dual-core without hyperthreading: 2 -> one cell, two dots
```

A braille cell has 8 dots, so one cell covers 8 cores: left column top→bottom
is cores 1–4, right column top→bottom is cores 5–8. A dot lights up when that
core was busy for at least `CPU_THRESHOLD` percent (default 25) since the last
run, so the cell is a snapshot of "which cores are doing something", not a bar
graph. Measured on this 16-core desktop:

| `CPU_THRESHOLD` | block | decoded | |
|---|---|---|---|
| 5 % | `⠂⠃` | cores 2, 9 and 10 | almost anything counts as busy |
| 25 % | `⠋⠠` | cores 1, 2, 5 and 15 | the default |
| 60 % | `⠀⠀` | none | idle machine |

On an 8-thread laptop that fits in a single character: `⣿` means all eight
threads busy, `⣀` means cores 4 and 8 busy — the bottom row of both columns.

To see the same numbers the script uses, straight from the kernel:

```sh
grep '^cpu[0-9]' /proc/stat          # one line per core, jiffies
top -1 -H                           # live load per thread
CPU_THRESHOLD=40 sh /opt/dwmblocks/sb-cpubars
```

`CPU_THRESHOLD` can be set per session in the shell, or permanently for the bar
(the old name `CPU_DREMPEL` is still read as a fallback)
by putting it in `~/.config/environment.d/`. A laptop that always looks empty
usually needs a lower value (a few busy cores, throttled by the fan policy); a
desktop that is always full needs a higher one.

## 10. Background

```sh
cd ~/
mkdir -p ~/Wallpapers
# copy or download an image, then pick the one to use:
cp ~/Downloads/image.png ~/Wallpapers/
feh --bg-fill ~/Wallpapers/image.png    # visible right away
echo ~/Wallpapers/image.png > ~/.config/wallpaper    # for every start
```

A ready-made example, CC0 wallpapers that come in sizes for large screens:

```sh
curl -o ~/Wallpapers/arch_nz.png https://roboticoverlords.org/wallpapers/arch_nz.png
feh --bg-fill ~/Wallpapers/arch_nz.png
echo ~/Wallpapers/arch_nz.png > ~/.config/wallpaper
```

`~/.xinitrc` reads that one line from `~/.config/wallpaper` and runs the same
`feh` command, so save it before the first restart. Without that file the
background simply stays black — nothing errors. `--bg-fill` scales the image to
the screen while keeping its ratio, and on several screens it draws one image
per screen. Only add `--no-xinerama` when you want a single image stretched
across all screens at once (that blurs a photo that was made for one screen);
for a repeated small pattern use `--bg-tile`, for stretching `--bg-scale`.

### 10b. Lock the screen after 15 minutes

Two small packages do this; there is no display manager here, so there is no
login screen to fall back on:

```sh
sudo pacman -S --needed xsecurelock xss-lock
```

`xsecurelock` is the actual lock screen: it blanks the display, grabs keyboard
and pointer, and asks for the user password. It needs no arguments and no
display manager. `xss-lock` is the listener that starts it: it reacts to the X
screen saver and DPMS events (and to logind suspend, which is a bonus on the
laptop). The timer is the X screen saver itself, so `~/.xinitrc` in this repo
starts the pair like this when both are installed:

```sh
xset s on
xset s 900 900                 # screen saver fires after 15 min idle
xset dpms 900 900 900          # panel blanks/powers off at the same time
xss-lock -- xsecurelock &
```

To try it without waiting fifteen minutes, either lock directly:

```sh
xsecurelock                    # or MOD+Shift+l in dwm
```

or lower the timeout for the current session only:

```sh
xset s 30 30                   # 30 seconds idle, only until the next login
```

Why not `xautolock`, which most dwm guides use: it is **not in the Arch
repositories**, only in the AUR, so `pacman -S xautolock` ends in
`target not found`. `xss-lock` is in `extra`, and it also locks on suspend,
which `xautolock` does not do on its own.

One thing worth knowing: this is idle-locking, so a laptop that is closed and
suspended needs the suspend side as well (step 8c covers the laptop tools);
`xss-lock` already covers that when it is running. For a manual lock there is
**MOD+Shift+l** in `dwm/config.h` (`spawn` with `SHCMD("xsecurelock")`). Note
that `spawn` runs through `sh -c`, so when xsecurelock is not installed the
shortcut does nothing at all — no error window, which makes it look like the
keybinding is broken. Check `which xsecurelock` first, and remember that a
changed `config.h` needs a rebuild **and** a dwm restart before the keys change.

### Videos: the guard that keeps the panel lit

Idle means "no keyboard, no mouse", so a 20-minute fullscreen YouTube video also
counts as idle and ends in a blank panel plus a password prompt. A browser
cannot prevent that on this session: it asks the session bus for
`org.freedesktop.ScreenSaver`, and nothing in a dwm session owns that name
(`dbus-send --session --dest=org.freedesktop.DBus /org/freedesktop/DBus
org.freedesktop.DBus.ListNames` shows no such entry), so the request goes
nowhere.

`dwmscripts/blank-guard.sh` closes that hole. Every 5 seconds it reads
`_NET_ACTIVE_WINDOW` and checks that window's `_NET_WM_STATE` for
`_NET_WM_STATE_FULLSCREEN` — the property dwm itself writes (`dwm.c:3744`), and
a browser that goes fullscreen asks dwm for it through a `_NET_WM_STATE` client
message (`dwm.c:1492`). While such a window is focused it runs
`xset s off -dpms`; when it is gone the 15-minute timers go back. MOD+Shift+l
still locks, because that runs xsecurelock directly instead of waiting for the
timer.

It starts from `autostart[]` in `dwm/config.h`, with an **absolute** path:
autostart execs without a shell, so `~` is not expanded. Check it by hand from a
terminal:

```sh
sh ~/dwm-setup/dwmscripts/blank-guard.sh -t    # one check, says what it found
xset q | grep -E "timeout:|DPMS is"            # normally 900 / DPMS is Enabled
```

`tests/fswin.c` in this repo maps a window and sends exactly the client message
a browser sends; that is how the guard was verified end to end on the laptop.
With that window up `xset q` reported `timeout: 0` and `DPMS is Disabled`, and
after it closed `timeout: 900` and `DPMS is Enabled` were back.

```sh
cc -o /tmp/fswin tests/fswin.c -lX11 && /tmp/fswin 8 &
sh ~/dwm-setup/dwmscripts/blank-guard.sh -t
```

### The same hole from the other side: `screensaver-service.py`

The guard above reacts to "a window is fullscreen". The cleaner version answers
the question the browser is actually asking: `dwmscripts/screensaver-service.py`
**owns** `org.freedesktop.ScreenSaver` on the session bus, implements
`Inhibit`/`UnInhibit` (plus the read-only methods a client asks for first), and
while at least one inhibitor is held it runs `xset s reset` every 10 seconds.
DPMS hangs off the same idle counter, so the panel stays lit; when the last
inhibitor goes away the 15-minute timer simply starts counting again. It stops
itself if something else already owns the name, so it cannot fight a desktop
environment.

Needs `python-dbus` and `python-gobject` (both in `extra`; python-dbus cannot
export objects on its own loop, hence the GLib one). It autostarts next to the
guard in `dwm/config.h`. Watch what an application really sends:

```sh
dbus-monitor --session "type=method_call,interface=org.freedesktop.ScreenSaver"
```

Verified on the laptop with a hand-made inhibitor and an X idle probe
(`XScreenSaverQueryInfo`):

```
met inhibitor, heartbeat 3s:   idle=1308 ms   til_or_since=898692 ms
                               idle=310 ms    til_or_since=899690 ms
zonder (handmatig xset q):     idle loopt op tot 900000 ms en het paneel dooft
```

Keeping both is deliberate: `Inhibit` only arrives from applications that ask
(the browsers do, many small players do not), while the fullscreen check catches
every window regardless. Neither one touches MOD+Shift+l.

#### Why this is hand-written and not a desktop environment's daemon

This is a re-implementation of a piece of a session, not a new idea: the
interface comes from the [idle inhibition
spec](https://people.freedesktop.org/~hadess/idle-inhibition-spec/re01.html),
GNOME runs it in gnome-settings-daemon/gnome-shell and KDE in its own screensaver
service. There is no session here to do it, so something has to own the name.

The off-the-shelf candidates were looked at and do not fit:

- `light-locker` (`extra`) owns `org.freedesktop.ScreenSaver`, but it delegates
  the actual lock to LightDM: `light-locker-command -l` switches to the greeter's
  VT. There is no display manager on these machines - `startx` from a console -
  so it would inhibit nicely and lock not at all, next to a GTK3 stack.
- `xfce4-screensaver` and `mate-screensaver` (both `extra`) do work without their
  desktop, but they take over locking too, which means dropping xss-lock,
  xsecurelock and MOD+Shift+l in favour of their own locker and keybinding.

With xss-lock and xsecurelock already doing the locking properly, the only thing
missing is the 140-line owner of one D-Bus name.

## 10c. Nightlight: redshift, with the location written down

`dwm/config.h` autostarts `redshift` (line ~470), so the nightlight is already
part of every session — there is no desktop-environment daemon behind it. What
the repo adds is `redshift/redshift.conf`, which belongs in `~/.config/`:

```sh
cp ~/dwm-setup/redshift/redshift.conf ~/.config/redshift.conf
pkill -x redshift; sleep 1; redshift &      # dwm restarts it at the next login
redshift -p 2>/dev/null | head -4           # shows the temperature it is at
```

Without that file redshift asks geoclue2 for the location, and on the laptop
the answer never arrives (`Unable to obtain GeoClue client path: Timeout was
reached` followed by `Unable to get location from provider.`), after which
redshift exits — that machine simply had no nightlight while the other two did.
A fixed latitude/longitude in the config skips the question; all three machines
are in the same house, so the same file is correct everywhere.

The key names matter: in redshift 1.12 they are `temp-day` and `temp-night` (a
bare `temp` prints `Unknown configuration setting \`temp\'`), and the location
comes from `location-provider=manual` plus a `[manual]` section with `lat` and
`lon` — not from `location-method` and not from a `[location]` section.

## 10d. The machine falls asleep when nobody is using it

dwm has no power management at all, but systemd does: logind has
`IdleAction=suspend` with `IdleActionSec=`, and that is the right place for it —
it suspends through the same path as the laptop lid switch, and `xss-lock`
listens for the resulting `PrepareForSleep`, so the screen is locked again on
resume without anything extra. It is also the reason the earlier pieces stay
intact: no new locker, no new keybinding.

The one thing missing in a dwm session is the trigger. logind counts
`IdleActionSec` from the moment the *session* says "the user walked away"
(`IdleHint` on the session object), and that is something a display manager or a
desktop shell sets. With `startx` and dwm nobody sets it, so it stays `no`
forever and the timer never starts:

```sh
loginctl show-session "$XDG_SESSION_ID" -p IdleHint -p IdleSince
#   IdleHint=no          <- always, on a machine without a desktop environment
```

`dwmscripts/idle-hint.sh` is the bridge, about twenty lines: every 15 seconds it
reads the X idle time with `xprintidle` — the same counter the 15-minute lock in
step 10b uses, so the two never disagree — and once no keyboard and no mouse has
lasted `IDLE_SUSPEND_MIN` minutes it sets that hint with
`busctl … SetIdleHint b true`. Suspending itself stays in logind.

Two cases keep the hint off on purpose, because a machine in use must not sleep:

- a focused **fullscreen** window (mpv, a game). `blank-guard.sh` switches DPMS
  off for that window, and the X idle counter keeps running while DPMS is off,
  so this script checks the window state itself.
- an application holding `org.freedesktop.ScreenSaver.Inhibit()` (a browser with
  a video in a normal window). That never reaches this script:
  `screensaver-service.py` takes a logind **idle inhibitor** for as long as any
  ScreenSaver inhibitor is held, and logind skips `IdleAction` while one is
  held. It is released again with the last inhibitor, and also when the client
  dies without asking — `Inhibit` is remembered per D-Bus sender, and a sender
  that is gone from the bus is dropped on the next tick.

### Installing it

```sh
sudo pacman -S --needed xprintidle

sudo mkdir -p /etc/systemd/logind.conf.d
sudo cp ~/dwm-setup/systemd/logind-idle-suspend.conf \
        /etc/systemd/logind.conf.d/60-idle-suspend.conf
# no restart of systemd-logind: reboot instead

# the delay per machine lives in the repo config, not in that file
grep IDLE_SUSPEND_MIN ~/dwm-setup/config/hosts/$(uname -n)
```

Why no `systemctl restart systemd-logind`: on fractal (2027-01-01) restarting
logind froze the machine hard — three crashes in an hour, each within seconds
of that command, journal tail lost, no kernel trace, power-cycle required.
Restarting logind revokes and regains the DRM device access of the running
X session, and this locally-built nvidia open module does not survive it.
A reboot loads the drop-in the normal way and costs nothing here.

The drop-in is the same on all three machines and holds `IdleActionSec=1min`:
that minute is logind's own pause after the session says "idle", **not** the
setting to change. The number to change is `IDLE_SUSPEND_MIN` in
`config/hosts/<hostname>` (30 on the laptop, 60 on the desktop, 45 on the
steam-machine; `0` or empty turns it off for that machine). After step 7 the
config has to be copied to `/opt/dwmblocks/` again, and `idle-hint.sh` starts
from `autostart[]` in `dwm/config.h`, so dwm needs `sudo make install` and a
restart of the session.

| moment | what happens |
|---|---|
| 15 min no input | screen blanks, `xsecurelock` asks for the password (step 10b) |
| `IDLE_SUSPEND_MIN` no input | `idle-hint.sh` sets `IdleHint=yes` |
| + 1 min | logind suspends; `xss-lock` has locked the screen on the way in |

### Checking it without waiting an hour

```sh
IDLE_SUSPEND_MIN=1 sh ~/dwm-setup/dwmscripts/idle-hint.sh -t
loginctl show-session "$XDG_SESSION_ID" -p IdleHint -p IdleSince
journalctl -b -u systemd-logind | grep -i idle
```

`-t` does one check and prints what it *would* decide; it never sets the hint
itself (that test, with `IdleActionSec=1min` live, is what suspended fractal
mid-typing on 2027-01-01 and looked exactly like a frozen pc). To see the
real chain without waiting an hour, lower nothing: let the running
`idle-hint.sh` set the hint at the machine's own threshold and watch
`loginctl show-session "$XDG_SESSION_ID" -p IdleHint -p IdleSince` fill in.
To watch who is holding what at this moment:

```sh
systemd-inhibit --list
#   xss-lock   … sleep … Lock screen first      delay
#   dwm        … idle  … video playing          block   <- only during a video
```

That last line appears the moment a browser inhibits and disappears with it; it
is how the video case was verified (a client that was killed without
`UnInhibit` released it too, within one heartbeat).

The fullscreen exception was verified the same way as in step 10b, with
`tests/fswin.c`: with that window focused the script printed
`focused window is fullscreen: hint stays no` and `IdleHint` stayed `no`; after
the window closed, the same command set it to `yes`.

### Suspend, not hibernate — and why

Suspend keeps RAM powered and wakes in a second or two; on a laptop it costs
roughly a percent or two of the battery per hour, which is why the laptop's
value is the lowest of the three. Hibernate writes RAM to disk and needs swap at
least as large as memory, which this hardware does not have:

```sh
free -h          # 62 GiB RAM on the desktop
swapon --show    # 16 GiB /home/swapfile (+ 12 GiB zram, not usable for hibernate)
```

So `IdleAction=hibernate` would fail there, and nothing in this setup pretends
otherwise. To make it real on one machine: a swapfile of at least the memory
size, `resume=` (or `resume_offset=`) on the kernel command line, a test with
`sudo systemctl hibernate`, and only then that value in the drop-in. On a laptop
the useful combination is `IdleAction=suspend-then-hibernate`, which suspends
now and only hibernates if it stays asleep longer than `SleepConfig`'s
`HibernateDelaySec` — same bridge, one different line in the drop-in.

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
pkill -x dwmblocks && dwmblocks &              # the new binary must actually start
```

`make install` only replaces the file on disk; the dwmblocks that is already
running keeps running with its old block list. After a change in `blocks.h` the
restart in the last line is the part people forget.

**When is restarting dwm dangerous:** `MOD+Shift+r` restarts dwm in place, but
when dwm is the client of `xinit`, quitting dwm also shuts down Xorg and every
X client goes with it. In practice `MOD+Shift+r` does not work reliably on this
machine; a new `config.h` (for example a different font size) only takes effect
after `exit` from the X session and a fresh `startx`.

## 12. Block missing or icons missing — work through this in order

**The script prints, but the bar shows nothing.**

```sh
ps -u "$USER" -o pid,lstart,cmd | grep -E "[d]wmblocks"   # is it running, and since when?
strings "$(command -v dwmblocks)" | grep -c sb-battery    # 1 = this binary knows the block
```

- `0` from `strings` → the installed binary predates the current `blocks.h`:
  `cd ~/dwm-setup/dwmblocks && make clean && make && sudo make install`.
- `1` but still nothing → the *running* process is the old one (it survives
  `make install`, and `MOD+Shift+r` does not restart it either):
  `pkill -x dwmblocks && dwmblocks &` or `exit` + `startx`.
- `ps` finds nothing at all → dwmblocks never started, or died; it is not in
  `~/.xinitrc` on purpose, so check `autostart[]` in `dwm/config.h` (step 8).
- `/opt/dwmblocks/sb-battery` missing or not 755 → block silently empty
  (step 7).

**Icons are missing** (calendar in front of the clock, battery, weather, the
volume speaker). Text is fine, only the glyphs disappear — dwm draws an
unavailable glyph from the first font, so there is often not even a box:

```sh
fc-list | grep -i "material design"        # font installed for THIS user?
fc-match "Material Design Icons"           # must be material-design-icons-extended.ttf
```

- `fc-match` returns `NotoSans` → step 4 was skipped, or the font went to
  another user's `~/.local/share/fonts` (never install it with `sudo`).
- `fc-match` is correct but the bar has no icons → dwm read the fonts when the
  session started; finish the session with `exit` and run `startx` again.
- Icons that are *boxes* instead of nothing, while other icons are fine → the
  codepoint is not in Material Design Icons. Older copies of `blocks.h` used
  `\uf2db`/`\uf073`, which are Nerd Font positions; they are replaced by the
  `\U000F0…` glyphs of this font.

## 12b. Optional: the NAS share (NFS, not part of dwm)

The NAS at 192.168.1.219 exports `/mnt/nas` to the whole /24, so every machine
on the LAN may mount it. The desktop mounts it through `/etc/fstab`:

```
192.168.1.219:/mnt/nas /mnt/nas nfs defaults,_netdev,x-systemd.automount,x-systemd.mount-timeout=30 0 0
```

Two additions compared to a plain `defaults` line, both about machines that are
not always on the network at boot: `_netdev` keeps the mount out of the local
boot sequence until the network is up, and `x-systemd.automount` does not mount
it at all but mounts it on first access to `/mnt/nas`. Without them a laptop
that boots on wifi waits for a mount that cannot work yet.

What has to be there: the `nfs-utils` package (provides `/usr/sbin/mount.nfs`;
`showmount -e 192.168.1.219` shows the export list) and an empty mount point.
Everything else is the same on all machines: uid and gid are 1000 on each of
them, and the export is `sec=sys`, so no credentials file is needed.

Check after editing fstab, before the next boot:

```sh
sudo mount /mnt/nas && findmnt /mnt/nas
```

Do not copy the other lines from the desktop fstab to another machine: the CIFS
lines there point at a credentials file in `/root`, and `LABEL=NASBACKUP` refers
to a disk that only exists in that machine.

## 12c. Optional: shell and pacman cosmetics (not part of dwm)

Nothing here is needed for the bar or the keys, it is the same shell setup on
all three machines so an ssh session feels the same everywhere.

**Pacman progress bar (Pac-Man eating the dots).** This is built into pacman,
one line in `/etc/pacman.conf`, in the `[options]` section:

```sh
sudo cp /etc/pacman.conf /etc/pacman.conf.bak.$(date +%F)
sudo sed -i '/^\[options\]/a ILoveCandy' /etc/pacman.conf
grep -n "ILoveCandy" /etc/pacman.conf      # one bare line, no "= yes"
sudo pacman -Sy                            # test
```

Two mistakes that are easy to make here, both seen for real. `ILoveCandy` is a
flag **without a value**: `ILoveCandy = yes` produces
`warning: ... directive 'ILoveCandy' in section 'options' not recognized` and
no candy (the option is still supported in pacman 7, its internal name is
`chomp`, visible with `strings /usr/bin/pacman | grep -i candy`). And it has to
be inserted in `[options]`, not appended to the file: at the end it lands in the
last repository section and pacman stops working, which is why there is a
backup first.

**zsh with oh-my-zsh.** Installed by git clone, not by a package (on this
network that is how the desktop has it too). `yay`/`paru` are not required, and
the popular `piquie` progress bar is not needed either; it is not in the Arch
repositories anyway, only in the AUR.

```sh
sudo pacman -S --needed zsh git
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
git clone https://github.com/zsh-users/zsh-syntax-highlighting ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
sed -i 's/^ZSH_THEME=.*/ZSH_THEME="avit"/; s/^plugins=.*/plugins=(git archlinux zsh-syntax-highlighting zsh-autosuggestions)/' ~/.zshrc
chsh -s /usr/bin/zsh
```

`--unattended` keeps the installer from asking questions and from changing the
login shell; the last line does that on purpose, and it only works because the
`zsh` package writes itself into `/etc/shells`. Test without switching with
`zsh` in a running session; undo with `chsh -s /usr/bin/bash`,
`rm -rf ~/.oh-my-zsh ~/.zshrc`.

Do not copy `~/.zshrc` between machines. It carries machine-specific exports
(`OPENSCADPATH`, an LM Studio `PATH` entry, a docker alias for the agent) that
are wrong or harmless-but-useless elsewhere; the theme and the plugin list above
are the part that is worth repeating.

The other things that were looked for and are **not in the repositories** (AUR
only, so `pacman -S` ends in `target not found`): `xautolock` (see step 10b),
`piquie`, `xidlehook`.

## 13. Pitfalls that are already solved here (no need to rediscover them)

- **Braille font**: `fonts[]` in `~/dwm-setup/dwm/config.h` has `Adwaita Mono`
  as the third font; Xft falls back per glyph (see `drw.c`). At 14 pt the cell
  is 32 px and fits exactly in the 33 px bar. 20 pt is clipped top and bottom,
  10 pt gives unreadable dots. Compare sizes with
  `~/dwm-setup/fonts/braille-maten.py` (which writes `fonts/braille-maten.png`)
  without restarting X.
- **Wifi icon showing "off" while connected**: `iw dev <iface> link` indents the
  `SSID:` line with a tab, so matching `^SSID:` never matches and `sb-net`
  falls through to the "down" glyph. The script now strips leading whitespace
  before the label. Check the two sources directly on the machine:
  `iw dev wlan0 link` and `nmcli -t -f device,type,state dev status`.
- **`termhandler` on GCC 14 and newer**: building a stock copy of dwmblocks
  stops with `error: passing argument 2 of 'signal' from incompatible pointer
  type` at `signal(SIGTERM, termhandler)`. Upstream declares the handler as
  `void termhandler()`, and newer GCC made that an error instead of a warning.
  The `dwmblocks/dwmblocks.c` in this repo already reads
  `void termhandler(int signum)` (prototype and definition), so build from
  `~/dwm-setup/dwmblocks`, not from a downloaded copy in `~`. On a copy you
  want to keep: add `int signum` to both places, or build with
  `make CFLAGS="-pedantic -Wall -Wno-deprecated-declarations -Os -Wno-error=incompatible-pointer-types"`.
  The leftover `returnStatus defined but not used` warning is upstream noise.
- **Cache in `~`**: all scripts write to
  `${XDG_CACHE_HOME:-$HOME/.cache}/dwmblocks/`. A relative cache name is wrong,
  because dwmblocks starts blocks with `$HOME` as working directory and then
  wrote `~/cpubarscache`.
- **`set -u` in the scripts**: an unset variable breaks a script silently at
  that line, so the host config must be loaded through
  `/opt/dwmblocks/config/host.sh`.
- **Permissions**: `755` on the scripts, not `711`.
- **`config/hosts/<hostname>`**: the name must match `hostname` exactly.
- **`$EDITOR` unset**: a bare `$EDITOR file` runs the file itself and gives
  `Permission denied`; every editor command in this guide uses `${EDITOR:-nano}`.
- **Modifier masks**: `MODKEY` is already `Mod4Mask`, so writing `MODKEY|Mod4Mask`
  adds nothing. Two places in `config.h` show this: the gap keys used to be
  `MOD+Mod4+…` and collided with tags 6–9/0, and the `rotatestack`/`inplacerotate`
  rules on `MOD4Mask + j/k` are identical to the `focusstack` rules on `MODKEY +
  j/k`. Check the effective combination, not the name.

## 14. Undoing everything

Everything lives in three places; clear them in reverse order:

```sh
cd ~/
sudo rm -rf /opt/dwmblocks
sudo rm -f /usr/local/bin/dwm /usr/local/bin/dwm-msg /usr/local/bin/dmenu /usr/local/bin/dwmblocks
rm -f ~/.xinitrc
rm -rf ~/.cache/dwmblocks ~/.config/wallpaper ~/.local/share/fonts/material-design-icons-extended.ttf
```
