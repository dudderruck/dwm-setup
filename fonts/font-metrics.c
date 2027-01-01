/* font-metrics.c — print the pixel height a font name gets on THIS X server.
 *
 * A point size is not a pixel size: Xft multiplies by the server's dpi, so
 * "monospace:size=12" is 37 px tall at 162 dpi and 22 px at 96 dpi. dwm sets
 * the bar height from the first font only (bh = drw->fonts->h + 2, see
 * dwm.c), so every other font in fonts[] must stay inside that number or it is
 * clipped. Measure before changing sizes on a machine you have not measured:
 *
 *   cc $(pkg-config --cflags freetype2) -o /tmp/font-metrics fonts/font-metrics.c -lX11 -lXft
 *   DISPLAY=:0 /tmp/font-metrics "monospace:size=12" "Adwaita Mono:size=14"
 *
 * The "bh" column is the bar height that font would produce if it were first.
 */
#include <stdio.h>
#include <X11/Xft/Xft.h>

int main(int argc, char **argv)
{
	Display *d = XOpenDisplay(NULL);
	if (!d) {
		printf("no X display (run as: DISPLAY=:0 %s ...)\n", argv[0]);
		return 1;
	}
	for (int i = 1; i < argc; i++) {
		XftFont *f = XftFontOpenName(d, DefaultScreen(d), argv[i]);
		if (!f) {
			printf("%-34s not found\n", argv[i]);
			continue;
		}
		printf("%-34s ascent=%3d descent=%3d height=%3d  bh=%d\n",
		       argv[i], f->ascent, f->descent, f->height, f->height + 2);
		XftFontClose(d, f);
	}
	XCloseDisplay(d);
	return 0;
}
