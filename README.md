# dwm-setup

Persoonlijke dwm-desktopopzet (Arch), versiebeheerd zodat verbeteringen traceerbaar zijn.

## Inhoud

| Map/bestand | Beschrijving |
|---|---|
| `dwm/` | dwm-flexipatch 6.8. Aan/uit te zetten patches staan in `patches.def.h`; nu aan: vanitygaps, rotatestack, cool_autostart, seamless restart, pertag, movestack, cfacts, renamed scratchpads, noborder, warp (+ tagicons/bar-indicators in kern). Eigen instellingen in `config.h`. Wordt geïnstalleerd naar `/usr/local/bin/dwm`. |
| `dmenu/` | Stock dmenu, geïnstalleerd naar `/usr/local/bin/dmenu`. Menu via `MOD+p` / `MOD+s`. |
| `dwmblocks/` | Actieve statusbar (`/usr/local/bin/dwmblocks`); blokken in `blocks.h` (temp, CPU-bars, disk ×2, updates, weer ×2, klok). |
| `dwmblockscripts/` | De scripts die dwmblocks aanroept (`sb-temp`, `sb-battery`, `sb-cpubars`, `sb-disk*`, `sb-forecast*`, `pacupdate`, `buienradar`). |
| `config/` | Hardware-agnostische configuratie: `common.sh` (standaarden) + `hosts/<hostname>` (per machine: sensor, weerlocaties). Scripts vallen netjes weg als hardware/tooling ontbreekt. |
| `dwmscripts/` | Overige scripts (o.a. `screenshot.sh`). |
| `xinitrc` | Kopie voor `~/.xinitrc`: alleen eenmaligs (nitrogen, flameshot, pavucontrol, xset) en `exec dwm`. Services (dunst, picom, redshift, dwmblocks) starten via `autostart[]` in `dwm/config.h`. |
| `fonts/` | `material-design-icons-extended.ttf` (nodig voor de bar-iconen). |

## Belangrijkste keys

- `MOD+p` — dmenu
- `MOD+s` / `MOD+grave` — scratchpad-terminal (alacritty); `MOD+Ctrl+s` plakt actief venster in scratchpad, `MOD+Shift+s` = flameshot (blijft)
- `MOD+Shift+Return` — alacritty (terminal)
- Volume — `MOD+Alt+↑` / `↓` / `m` (pactl + OSD via dunst). De blauwe F8–F11-functies van de
  Kinesis Freestyle2 leveren onder Linux geen keysym (hid-generic interpreteert die HID-interface
  niet), dlatego volume een gewone combinatie is; de XF86-regels blijven staan voor een gewoon toetsenbord
- `MOD+Shift+j/k` — movestack (focus blijft, stack roteert)
- `MOD+Shift+h/l/o` — cfact groter/kleiner/reset
- `MOD+b` — bar aan/uit, `MOD+Shift+c` — venster sluiten, `MOD+Shift+r` — dwm herstarten (live), `MOD+Shift+q` — dwm afsluiten
- `MOD+Alt+u/i/o/6-0` — gap-bediening (vanitygaps). Let op: dit was `MOD+Mod4+…`, maar dat is
  identiek aan `MOD` omdat `MODKEY` al `Mod4Mask` is; die regels botsen met tags 6–9/0 en `MOD+u/i`
- Elke tag onthoudt eigen layout/scratchpad-state (pertag)

## Hardware-agnostisch overzetten

Elk blokscript valt netjes weg (printt niets) als de hardware of tooling ontbreekt:
`sb-temp` detecteert de CPU-sensor automatisch (voorkeur via `TEMP_SENSOR`), `sb-battery`
toont niets op een desktop, `sb-forecast2/3` tonen niets als `WEER_LOC1/2` leeg is,
`pacupdate` valt weg buiten Arch.

Per machine hoort één bestand `config/hosts/<hostname>` (zie `config/hosts/VOORBEELD`)
met sensor-voorkeur en weerlocaties. Alles anders staat in `config/common.sh`.

## Installatie

De volledige handleiding voor een schone Arch-install staat in
[`INSTALL.md`](INSTALL.md): stap voor stap, met elke opdracht beginend in `~/`
dus zonder twijfel over paden. Hier de korte versie (uitgangspunt: u staat in
`~/dwm-setup`):

```sh
# dwm
cd ~/dwm-setup/dwm && sudo make install

# dmenu
cd ~/dwm-setup/dmenu && sudo make install

# dwmblocks + scripts + config (scripts verwachten /opt/dwmblocks/)
cd ~/dwm-setup/dwmblocks && sudo make install
sudo mkdir -p /opt/dwmblocks
sudo cp ~/dwm-setup/dwmblockscripts/* /opt/dwmblocks/
sudo cp -r ~/dwm-setup/config /opt/dwmblocks/config
sudo chmod 755 /opt/dwmblocks/sb-* /opt/dwmblocks/pacupdate /opt/dwmblocks/buienradar

# xinitrc
cd ~/dwm-setup && cp xinitrc ~/.xinitrc && chmod +x ~/.xinitrc
```

Op een nieuwe machine: na `git clone` eerst `cp ~/dwm-setup/config/hosts/VOORBEELD ~/dwm-setup/config/hosts/$(hostname)`
aanpassen en dan hierboven installeren.

## Synchronisatie

Deze repo is de bron. De mappen `~/dwm`, `~/dwmblocks` en `~/dwmblockscripts`
die hier ooit uit kwamen, zijn niet meer actueel: wat telt staat in
`~/dwm-setup/` en de draaiende kopieën staan in `/usr/local/bin/` (binaries)
en `/opt/dwmblocks/` (scripts + config). Na een wijziging in `~/dwm-setup/`
dat bestand opnieuw kopiëren of installeren, anders verandert er niets.
