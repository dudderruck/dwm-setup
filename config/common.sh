# common.sh — standaardvariabelen voor alle hosts.
# Een hosts/<hostname>-bestand mag deze overschrijven.

# Voorkeurssensor voor sb-temp (chipnaam uit `sensors`).
# Wordt niet gevonden? dan valt sb-temp automatisch terug op
# Tccd1 / Tctl / Package id 0 / Tdie / temp1.
TEMP_SENSOR="k10temp-pci-00c3"

# Locaties voor de weer-blokken (wttr.in-namen).
WEER_LOC1="Burum"
WEER_LOC2="Pecs"

# GPS voor buienradar (lat|lon).
BUIEN_LAT="52.01"
BUIEN_LON="4.36"
