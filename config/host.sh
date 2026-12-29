# host.sh — laadt per-host configuratie.
# Aanroeper heeft HOSTCONF (pad naar deze configmap) al gezet.
# Volgorde: common-standaarden, daarna hosts/<hostname> als die bestaat.

. "$HOSTCONF/common.sh"
if [ -f "$HOSTCONF/hosts/$(hostname)" ]; then
	. "$HOSTCONF/hosts/$(hostname)"
fi
