# Installatie op een schone Arch-install

Stap-voor-stap handleiding. Elke opdracht begint expliciet in `~/`, dus u kunt
stap voor stap kopiëren zonder te hoeven onthouden in welke map u staat.

**Twee locaties, niet door elkaar halen:**

| wat | waar | wie |
|---|---|---|
| de broncode / werkkopie (deze repo) | `~/dwm-setup/` | u, met `git` |
| de geïnstalleerde binaire bestanden | `/usr/local/bin/` | `sudo` |
| de statusbalk-scripts en hun config | `/opt/dwmblocks/` | `sudo` |
| cache van de scripts | `~/.cache/dwmblocks/` | u (via `XDG_CACHE_HOME`) |

De scripts in `~/dwm-setup/dwmblockscripts/` zijn de **bron**; dwmblocks roept
altijd de kopie in `/opt/dwmblocks/` aan. Na een wijziging in `~/` dus opnieuw
kopiëren naar `/opt/dwmblocks/`, anders ziet u niets veranderen.

De repo mag overal staan, maar alle opdrachten hier gaan uit van `~/dwm-setup`.
Staat hij elders, maak dan één symlink:

```sh
ln -s ~/Ergens/Anders/dwm-setup ~/dwm-setup
```

Op deze machine is dat al gedaan: `~/dwm-setup` is zo'n symlink naar
`~/Documents/Strata/Workspace/dwm-setup`.

---

## 0. Uitgangspunt

U heeft een baseline Arch (na `archinstall` of handmatig) met een gebruiker, en
`sudo` werkt. X is nog niet geïnstalleerd. Er is geen display manager; deze
setup start via `xinit` (`startx`).

## 1. Packages

```sh
cd ~/
sudo pacman -S --needed base-devel libx11 libxinerama libxft fontconfig \
    xorg-xinit xorg-server xorg-xrandr xorg-xset xorg-xrdb \
    alacritty nitrogen flameshot pavucontrol \
    dunst picom redshift networkmanager \
    noto-fonts noto-fonts-emoji adwaita-fonts \
    curl jq lm_sensors pacman-contrib upower \
    pipewire wireplumber
```

Waarom de opvallendere namen:

- `adwaita-fonts` — levert `Adwaita Mono`, **verplicht**: de CPU-balk tekent
  braille-glyphs (U+2800–U+28FF) en `monospace` (Noto Sans Mono) heeft die niet.
- `noto-fonts` — het eigenlijke balkfont (`fonts[0]`).
- `pacman-contrib` — `checkupdates` voor het update-blok.
- `lm_sensors` — `sensors` voor het temperatuurblok.
- `pipewire`/`wireplumber` + `pavucontrol` — `pactl` doet de volumetoetsen.

## 2. Repo ophalen in `~`

```sh
cd ~/
git clone https://github.com/dudderruck/dwm-setup.git dwm-setup
cd ~/dwm-setup
```

Alles hieronder speelt zich af in `~/dwm-setup`.

## 3. Per-machine config maken (vóór het installeren)

```sh
cd ~/dwm-setup
cp config/hosts/VOORBEELD "config/hosts/$(hostname)"
$EDITOR "config/hosts/$(hostname)"
```

`config/hosts/<hostname>` moet exact de uitvoer van `hostname` heten, anders
valt alles terug op `config/common.sh`. Daarin staan `TEMP_SENSOR`,
`WEER_LOC1`, `WEER_LOC2`, `BUIEN_LAT`, `BUIEN_LON`. Sensornamen ziet u met:

```sh
cd ~/dwm-setup
sensors | grep -E "^[a-z0-9]+-"
```

## 4. Font voor de bar-iconen

```sh
cd ~/dwm-setup
mkdir -p ~/.local/share/fonts
cp fonts/material-design-icons-extended.ttf ~/.local/share/fonts/
fc-cache -f
fc-list | grep -i "material design"
```

Zonder dit font worden de `󰔏`-iconen in `dwmblocks/blocks.h` lege vakjes (tofu).

### 4b. BarMaten: alleen voor de fontmaat-test

`dwmblocks/blocks.h` staat nu bovenaan een testblok `sb-maten` dat alle
fontmaten naast elkaar toont. Dat kan niet met een gewoon font: dwm kiest per
teken één grootte. Daarom bouwt `fonts/matenfont.py` een font met negen
private-use codes (U+E201..E209), elk al op de pixelgrootte van die maat op
deze server (162 dpi):

```sh
cd ~/dwm-setup/fonts
python3 matenfont.py                 # schrijft fonts/BarMaten.ttf
cp BarMaten.ttf ~/.local/share/fonts/
fc-cache -f
fc-match "BarMaten:size=14"          # moet BarMaten.ttf teruggeven
```

`fonts[]` in `dwm/config.h` heeft daarvoor als vierde entry `"BarMaten:size=14"`.
Kies je maat in de balk, haal dan het testblok uit `blocks.h` en deze entry uit
`config.h`, en zet de gekozen maat bij `Adwaita Mono`. Zonder het font blijft
het testblok lege vakjes tonen; het doet de rest van de bar niets.

## 5. dmenu bouwen en installeren

```sh
cd ~/dwm-setup/dmenu
make clean && make
sudo make install
```

Landt in `/usr/local/bin/dmenu` (`MOD+p`).

## 6. dwm bouwen en installeren

```sh
cd ~/dwm-setup/dwm
make clean && make
sudo make install
```

Landt in `/usr/local/bin/dwm`. Aan/uit-zetten van patches staat in
`~/dwm-setup/dwm/patches.def.h`, eigen instellingen (keys, kleuren, fonts,
`autostart[]`) in `~/dwm-setup/dwm/config.h`.

Let op: `config.h` is **niet** `config.def.h`. De installatie kopieert de binary
uit `~/dwm-setup/dwm/dwm`; een handmatig gebouwde binary in `~` doet niets.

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

Die `chmod 755` is geen formaliteit: permissie `711` maakt een shell-script
onuitvoerbaar voor u (`rc=126`) en dan verdwijnt er stil een blok uit de balk.

Controleer per blok direct, voordat u X start:

```sh
cd ~/
for s in /opt/dwmblocks/sb-temp /opt/dwmblocks/sb-cpubars /opt/dwmblocks/sb-battery \
         /opt/dwmblocks/sb-disk-root /opt/dwmblocks/sb-disk /opt/dwmblocks/pacupdate \
         "/opt/dwmblocks/sb-weather 1" "/opt/dwmblocks/sb-weather 2"; do
  printf "%-34s -> " "$s"; sh -c "$s"; echo "rc=$?"
done
```

Een blok mag leeg zijn (geen batterij, geen `WEER_LOC2`), maar mag geen
foutmelding geven.

## 8. `~/.xinitrc`

```sh
cd ~/dwm-setup
cp xinitrc ~/.xinitrc
chmod +x ~/.xinitrc
```

Deze `xinitrc` doet alleen eenmaligs (nitrogen, flameshot, pavucontrol, xset) en
`exec dwm`. Langlopende services — `dunst`, `picom -f`, `redshift`,
`dwmblocks` — starten via `autostart[]` in `~/dwm-setup/dwm/config.h`, zodat dwm
ze live houdt en opnieuw opstart. Zet ze dus **niet** ook in `~/.xinitrc`, anders
draait er straks dubbel.

## 9. Eerste start

```sh
cd ~/
startx
```

Controle in de balk: temperatuur, de twee braille-blokjes (CPU per core), eventueel
batterij, twee disk-vakken, aantal updates, twee weer-iconen, klok.

## 10. Achtergrond

```sh
cd ~/
nitrogen --set-auto ~/Achtergronden   # of: --set-centered
nitrogen --save                       # schrijft ~/.config/nitrogen/bg-saved.cfg
```

`~/.xinitrc` draait `nitrogen --restore`, dus dat moet vóór de eerste herstart.

## 11. Bijwerken na een wijziging

```sh
# alleen een status-script (snelste)
cd ~/dwm-setup
sudo cp dwmblockscripts/sb-cpubars /opt/dwmblocks/sb-cpubars
sudo chmod 755 /opt/dwmblocks/sb-cpubars

# config van de scripts (host-instellingen)
cd ~/dwm-setup
sudo cp -r config /opt/dwmblocks/

# dwm of dwmblocks zelf
cd ~/dwm-setup/dwm && sudo make install        # dwm
cd ~/dwm-setup/dwmblocks && sudo make install  # dwmblocks
```

**Wanneer is een dwm-herstart gevaarlijk:** `MOD+Shift+r` herstart dwm live,
maar als dwm de client van `xinit` is, sluit afsluiten van dwm ook Xorg af en
gaan alle X-clients mee. Een nieuwe `config.h` (bijvoorbeeld een andere
fontgrootte) werkt pas na `exit` in de X-sessie en opnieuw `startx`.

## 12. Valkuilen die hier al in zitten (niet opnieuw uitzoeken)

- **Braille-font**: `fonts[]` in `~/dwm-setup/dwm/config.h` heeft `Adwaita Mono`
  als derde font; Xft valt per teken terug (zie `drw.c`). Op 14 pt is de cel
  32 px en past die precies in de balk van 33 px. 20 pt wordt boven en onder
  afgekapt, 10 pt zijn onleesbare stippen. Maten vergelijkt u met
  `~/dwm-setup/fonts/braille-maten.py` (die schrijft `fonts/braille-maten.png`),
  zonder X te herstarten.
- **Cache in `~`**: alle scripts schrijven naar `${XDG_CACHE_HOME:-$HOME/.cache}/dwmblocks/`.
  Een relatief cache-naam is fout, want dwmblocks start blokken met `$HOME` als
  werkmap en schreef dan `~/cpubarscache`.
- **`set -u` in de scripts**: een ongezet variabel in een script breekt het stil
  op de betreffende regel; de host-config moet dus geladen zijn via
  `/opt/dwmblocks/config/host.sh`.
- **Permissies**: `755` op de scripts, niet `711`.
- **`config/hosts/<hostname>`**: naam moet exact matchen met `hostname`.

## 13. Terugdraaien

Alles staat op drie plekken; veeg ze af in omgekeerde volgorde:

```sh
cd ~/
sudo rm -rf /opt/dwmblocks
sudo rm -f /usr/local/bin/dwm /usr/local/bin/dwm-msg /usr/local/bin/dmenu /usr/local/bin/dwmblocks
rm -f ~/.xinitrc
rm -rf ~/.cache/dwmblocks ~/.local/share/fonts/material-design-icons-extended.ttf
```
