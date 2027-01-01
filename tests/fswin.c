/* fswin.c — stand-in for a browser putting a video fullscreen.
 * Maps a small window, then sends the same _NET_WM_STATE client message to the
 * root window that Chromium/Firefox send, so dwm fullscreenes the window and
 * writes _NET_WM_STATE on it. Used to test dwmscripts/blank-guard.sh.
 *
 *   cc -o fswin fswin.c -lX11 && ./fswin 6
 */
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	Display *dpy;
	Window win, root;
	XEvent ev;
	Atom net_wm_state, fullscreen, WM_PROTOCOLS, WM_DELETE_WINDOW;
	int secs = argc > 1 ? atoi(argv[1]) : 5;

	if (!(dpy = XOpenDisplay(NULL))) { fprintf(stderr, "no display\n"); return 1; }
	root = DefaultRootWindow(dpy);
	net_wm_state = XInternAtom(dpy, "_NET_WM_STATE", False);
	fullscreen   = XInternAtom(dpy, "_NET_WM_STATE_FULLSCREEN", False);
	WM_PROTOCOLS = XInternAtom(dpy, "WM_PROTOCOLS", False);
	WM_DELETE_WINDOW = XInternAtom(dpy, "WM_DELETE_WINDOW", False);

	win = XCreateSimpleWindow(dpy, root, 100, 100, 300, 200, 1, 0, WhitePixel(dpy, DefaultScreen(dpy)));
	XSelectInput(dpy, win, ExposureMask | StructureNotifyMask);
	XSetWMProtocols(dpy, win, &WM_DELETE_WINDOW, 1);
	XMapWindow(dpy, win);
	XSync(dpy, False);

	/* _NET_WM_STATE, add (=1), _NET_WM_STATE_FULLSCREEN, source (=2) */
	ev.type = ClientMessage;
	ev.xclient.window = win;
	ev.xclient.message_type = net_wm_state;
	ev.xclient.format = 32;
	ev.xclient.data.l[0] = 1;
	ev.xclient.data.l[1] = fullscreen;
	ev.xclient.data.l[2] = 0;
	ev.xclient.data.l[3] = 2;
	ev.xclient.data.l[4] = 0;
	XSendEvent(dpy, root, False, SubstructureNotifyMask, &ev);
	XSync(dpy, False);

	sleep(secs);
	XDestroyWindow(dpy, win);
	XCloseDisplay(dpy);
	return 0;
}
