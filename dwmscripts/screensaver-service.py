#!/usr/bin/python3
"""screensaver-service.py — the org.freedesktop.ScreenSaver session service.

Why: Chromium and Firefox do not touch X directly when a video plays. They ask
the session bus for org.freedesktop.ScreenSaver and call Inhibit("Mozilla",
"..."). In a plain dwm session nobody owns that name, so the call fails and the
15-minute "xset s 900" / DPMS timer in ~/.xinitrc keeps running: the panel
blanks halfway through a video.

What this does: it owns that name, remembers who inhibited, and while at least
one inhibitor is held it resets the X idle counter every HEARTBEAT seconds
("xset s reset"). DPMS hangs off the same idle counter, so both the screen
saver and the panel blanking stay behind. When the last inhibitor goes away the
15-minute timers simply start counting again, nothing needs restoring.

Needs python-dbus and pygobject (both `python-dbus` and `python-gobject`, in
extra; pygobject is already a dependency of much of a desktop) and xset.
python-dbus cannot export objects on its own main loop, hence the GLib loop.

Run it from autostart[] in dwm/config.h, or test it by hand:

    python3 ~/dwm-setup/dwmscripts/screensaver-service.py -v
    busctl --user list | grep -i screensaver
    loginctl lock-session          # not for this: that is logind, see xss-lock

To see the calls an application really makes, watch a browser play a video:

    dbus-monitor --session "type=method_call,interface=org.freedesktop.ScreenSaver"
"""

import argparse
import signal
import subprocess
import sys

import dbus
import dbus.service
import dbus.mainloop.glib
from gi.repository import GLib

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)   # must precede SessionBus

BUS_NAME = "org.freedesktop.ScreenSaver"
OBJ_PATH = "/ScreenSaver"
IFACE = "org.freedesktop.ScreenSaver"

inhibitors = {}          # cookie -> (application, reason)
next_cookie = [1]
heartbeat = [10]         # seconds between idle resets
verbose = [False]


def log(*a):
    if verbose[0]:
        print(*a, file=sys.stderr, flush=True)


def reset_idle():
    # One X call, wrapped by xset. This is what actually keeps DPMS quiet.
    subprocess.run(["xset", "s", "reset"], check=False)


class ScreenSaver(dbus.service.Object):
    @dbus.service.method(IFACE, in_signature="ss", out_signature="u")
    def Inhibit(self, application, reason):
        cookie = next_cookie[0]
        next_cookie[0] += 1
        inhibitors[cookie] = (application, reason)
        log(f"Inhibit  #{cookie}: {application!r} {reason!r} "
            f"({len(inhibitors)} active)")
        reset_idle()
        return cookie

    @dbus.service.method(IFACE, in_signature="u", out_signature="")
    def UnInhibit(self, cookie):
        gone = inhibitors.pop(cookie, None)
        log(f"UnInhibit #{cookie}: {gone!r} "
            f"({len(inhibitors)} active)")

    # The rest of the interface is read-only decoration; browsers ask for it
    # before inhibiting and treat a missing method as "screensaver is on".
    @dbus.service.method(IFACE, in_signature="", out_signature="b")
    def GetActive(self):
        return bool(inhibitors)

    @dbus.service.method(IFACE, in_signature="", out_signature="s")
    def GetStatus(self):
        return "ScreenSaverInhibit" if inhibitors else "ScreenSaverUnInhibit"

    @dbus.service.method(IFACE, in_signature="", out_signature="")
    def Suspend(self):
        log("Suspend requested: locking now would be the app's own wish")

    @dbus.service.method(IFACE, in_signature="", out_signature="")
    def Lock(self):
        log("Lock requested")

    @dbus.service.method(IFACE, in_signature="", out_signature="s")
    def get_identifier(self):
        return "dwm"

    @dbus.service.method(IFACE, in_signature="", out_signature="s")
    def get_name(self):
        return "dwm"

    @dbus.service.method(IFACE, in_signature="", out_signature="s")
    def get_version(self):
        return "1.0"

    @dbus.service.method(IFACE, in_signature="", out_signature="s")
    def get_supported(self):
        return "ScreenSaverIsRunning,ScreenSaverInhibit"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("-v", "--verbose", action="store_true",
                    help="print every Inhibit/UnInhibit on stderr")
    ap.add_argument("--heartbeat", type=int, default=10,
                    help="seconds between idle resets while inhibited (10)")
    args = ap.parse_args()
    verbose[0] = args.verbose
    heartbeat[0] = max(1, args.heartbeat)

    bus = dbus.SessionBus()
    try:
        bus.request_name(BUS_NAME)
    except dbus.exceptions.DBusException as exc:
        # A desktop environment already owns the name; two owners is a race,
        # so stop quietly instead of fighting over it.
        print(f"{BUS_NAME} already owned, not starting ({exc})", file=sys.stderr)
        return 0

    ScreenSaver(bus, OBJ_PATH)
    log(f"owning {BUS_NAME}, heartbeat {heartbeat[0]}s")

    loop = GLib.MainLoop()

    def tick():
        log(f"tick: {len(inhibitors)} inhibitor(s)")
        if inhibitors:
            reset_idle()
        return True                      # keep the timeout registered

    GLib.timeout_add_seconds(heartbeat[0], tick)

    def quit(*_):
        loop.quit()

    signal.signal(signal.SIGTERM, quit)
    signal.signal(signal.SIGINT, quit)
    loop.run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
