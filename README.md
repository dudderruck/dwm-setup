# dwm-setup

Persoonlijke dwm-desktopopzet (Arch), versiebeheerd zodat verbeteringen traceerbaar zijn.

## Inhoud

| Map/bestand | Beschrijving |
|---|---|
| `dwm/` | Actieve dwm-build (6.3 + flexipatch-set: vanitygaps, rotatestack, cool_autostart, bar_indicators, tag icons, seamless restart, ipc). Wordt geïnstalleerd naar `/usr/local/bin/dwm`. |
| `dmenu/` | Stock dmenu, geïnstalleerd naar `/usr/local/bin/dmenu`. Menu via `MOD+p` / `MOD+s`. |
| `dwmblocks/` | Actieve statusbar (`/usr/local/bin/dwmblocks`); blokken in `blocks.h` (temp, CPU-bars, disk ×2, updates, weer ×2, klok). |
| `dwmblockscripts/` | De scripts die dwmblocks aanroept (`sb-cpubars`, `sb-disk*`, `sb-forecast*`, `pacupdate`, `buienradar`). |
| `dwmscripts/` | Overige scripts (o.a. `screenshot.sh`). |
| `xinitrc` | Kopie van `~/.xinitrc`: start dunst, pavucontrol, flameshot, dwmblocks en dwm in een while-loop. |
| `fonts/` | `material-design-icons-extended.ttf` (nodig voor de bar-iconen). |

## Belangrijkste keys

- `MOD+p` / `MOD+s` — dmenu
- `MOD+Shift+Return` — alacritty (terminal)
- `MOD+Shift+s` — flameshot
- `MOD+b` — bar aan/uit, `MOD+Shift+c` — venster sluiten, `MOD+Shift+q` — dwm afsluiten
- `MOD+Mod4+u/i/o/6-0` — gap-bediening (vanitygaps)

## Installatie

```sh
# dwm
cd dwm && sudo make install

# dmenu
cd dmenu && sudo make install

# dwmblocks + scripts (scripts verwachten /opt/dwmblocks/)
cd dwmblocks && sudo make install
sudo mkdir -p /opt/dwmblocks && sudo cp ../dwmblockscripts/sb-* ../dwmblockscripts/pacupdate /opt/dwmblocks/
```

## Synchronisatie

De mappen in `~` (`~/dwm`, `~/dwmblocks`, `~/dwmblockscripts`) zijn de werkkopieën.
Wijzigingen hierin hier vastleggen (of straks omkeren: deze repo als bron gebruiken).
