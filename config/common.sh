# common.sh — default variables for every host.
# A hosts/<hostname> file may override any of these.

# Preferred sensor for sb-temp (chip name as printed by `sensors`).
# Not found? then sb-temp falls back automatically to
# Tccd1 / Tctl / Package id 0 / Tdie / temp1.
TEMP_SENSOR="k10temp-pci-00c3"

# Locations for the weather blocks (wttr.in names).
WEATHER_LOC1="Burum"
WEATHER_LOC2="Pecs"

# GPS for buienradar (lat / lon), used by dwmblockscripts/buienradar.
SHOWER_LAT="52.01"
SHOWER_LON="4.36"

# Deliberately NOT set here, so sb-net detects the interfaces from
# /sys/class/net on every machine:
#   NET_ETH / NET_WLAN   interface name; set-but-empty ("") disables that kind
#                        (a laptop without an ethernet port: NET_ETH="")
#   CPU_THRESHOLD        braille load block: percent a core must reach to light
#                        a dot (default 25; a laptop with few threads needs less)
