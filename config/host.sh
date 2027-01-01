# host.sh — loads the per-host configuration.
# The caller has already set HOSTCONF (path to this config directory).
# Order: common defaults, then hosts/<nodename> if it exists.
# uname -n, not hostname: that binary is from inetutils and a minimal install
# does not have it (the steam-machine does not), and an empty name here silently
# loads no per-host file at all.

. "$HOSTCONF/common.sh"
_host=$(uname -n)
if [ -f "$HOSTCONF/hosts/$_host" ]; then
	. "$HOSTCONF/hosts/$_host"
fi

# The names were translated from Dutch to English. A hosts/<hostname> file
# written before that rename may still set the old name; when it does, the old
# name wins, so nothing on an existing machine stops working. New files should
# use the English names only.
_compat () { # <new name> <old name>
	eval "[ -n \"\${$2:-}\" ]" && eval "$1=\"\${$2}\""
}
_compat WEATHER_LOC1 WEER_LOC1
_compat WEATHER_LOC2 WEER_LOC2
_compat SHOWER_LAT   BUIEN_LAT
_compat SHOWER_LON   BUIEN_LON
