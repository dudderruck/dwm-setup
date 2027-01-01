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


idle_lock = [None]         # systemd-inhibit process, while anything inhibits


def update_idle_lock():
    """Second half: an inhibited video must also stop the machine from sleeping.

    Since this session suspends on logind's IdleAction (see
    systemd/logind-idle-suspend.conf and dwmscripts/idle-hint.sh), an
    application that holds a ScreenSaver inhibitor has to be heard by logind too.
    logind's own mechanism is an inhibitor with what="idle": while one is held,
    IdleAction is skipped. systemd-inhibit holds it for exactly as long as its
    process runs, so the lifetime matches: started with the first ScreenSaver
    inhibitor, terminated with the last one."""
    if inhibitors and idle_lock[0] is None:
        try:
            idle_lock[0] = subprocess.Popen(
                ["systemd-inhibit", "--what=idle", "--who=dwm",
                 "--why=video playing", "--mode=block", "sleep", "infinity"],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            log("logind idle inhibitor taken")
        except OSError as exc:
            # No systemd-inhibit: videos still keep the panel lit, but a very
            # long one could end in a suspend. Worth knowing, not worth dying.
            log(f"could not take the logind idle inhibitor ({exc})")
    elif not inhibitors and idle_lock[0] is not None:
        idle_lock[0].terminate()
        idle_lock[0] = None
        log("logind idle inhibitor released")


class ScreenSaver(dbus.service.Object):
    @dbus.service.method(IFACE, in_signature="ss", out_signature="u",
                         sender_keyword="sender")
    def Inhibit(self, application, reason, sender=None):
        cookie = next_cookie[0]
        next_cookie[0] += 1
        # The sender is the unique bus name (":1.234") of that client. It is
        # needed to clean up after a client that dies without UnInhibit, see
        # drop_dead_clients() below; "Mozilla" alone never identifies anything.
        inhibitors[cookie] = (application, reason, sender)
        log(f"Inhibit  #{cookie}: {application!r} {reason!r} "
            f"({len(inhibitors)} active)")
        reset_idle()
        update_idle_lock()
        return cookie

    @dbus.service.method(IFACE, in_signature="u", out_signature="")
    def UnInhibit(self, cookie):
        gone = inhibitors.pop(cookie, None)
        log(f"UnInhibit #{cookie}: {gone!r} "
            f"({len(inhibitors)} active)")
        # A client that crashes never calls UnInhibit; the D-Bus name of that
        # client disappears instead, so also check on every tick (see below).
        update_idle_lock()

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

    def drop_dead_clients():
        # A browser tab or a player that is killed never calls UnInhibit. Its
        # unique bus name is gone from the bus, and the inhibitor has to go with
        # it — otherwise one crash would keep this machine awake forever.
        dbus_if = dbus.Interface(bus.get_object("org.freedesktop.DBus",
                                                "/org/freedesktop/DBus"),
                                 "org.freedesktop.DBus")
        names = set(dbus_if.ListNames())
        for cookie in list(inhibitors):
            sender = inhibitors[cookie][2]
            if sender is not None and sender not in names:
                log(f"cookie #{cookie} belonged to {sender}, gone from the bus")
                inhibitors.pop(cookie, None)

    def tick():
        log(f"tick: {len(inhibitors)} inhibitor(s)")
        if inhibitors:
            reset_idle()
        drop_dead_clients()
        update_idle_lock()
        return True                      # keep the timeout registered

    GLib.timeout_add_seconds(heartbeat[0], tick)

    def quit(*_):
        # Never leave an "idle" inhibitor behind: logind drops it when this
        # process dies, but the systemd-inhibit child would outlive us.
        if idle_lock[0] is not None:
            idle_lock[0].terminate()
        loop.quit()

    signal.signal(signal.SIGTERM, quit)
    signal.signal(signal.SIGINT, quit)
    loop.run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
