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
