// This file decides WHICH blocks appear in the bar and how often they update.
// The list is compiled into the dwmblocks binary, so a change here only shows
// up after: make && sudo make install && restart dwmblocks (step 7b).
// A script that prints fine in the terminal still shows nothing in the bar
// until it is listed below.
//
//	{"<icon>", "<command>", <interval in seconds>, <signal number>}
//
// icon      printed before the output; must be a Material Design Icons glyph
//           (installed in step 4), or "" when the script prints its own icon
//           (battery, weather and volume do that).
// interval  how often dwmblocks runs the command; 0 = only on a signal.
// signal    n means SIGRTMIN+n. The volume keys send `pkill -RTMIN+10
//           dwmblocks`, so the volume block listens on 10.
//
// Comment a line out with // to drop a block; copy a line to add one.
// A block with nothing to say prints nothing (no battery on a desktop, empty
// WEATHER_LOC2) and leaves only the " | " separator.
static const Block blocks[] = {
	/*Icon*/	/*Command*/		/*Update Interval*/	/*Update Signal*/
	{"󰔏 ", "/opt/dwmblocks/sb-temp", 30, 0},              // CPU temperature (sensor: config/hosts/<hostname>)
	{"󰻠 ", "/opt/dwmblocks/sb-cpubars", 5, 0},            // braille load bars, one per core
	{"", "/opt/dwmblocks/sb-battery", 60, 0},             // laptop: icon + percentage; empty on a desktop
	{"", "/opt/dwmblocks/sb-net", 30, 0},                 // one glyph per link: wired, mobile, wifi (SSID off by default)
	{"󰿠 ", "/opt/dwmblocks/sb-disk-root", 360, 0},        // "/" usage, always in terabytes
	{"󰠦 ", "/opt/dwmblocks/sb-disk", 360, 0},             // "/home" usage, always in terabytes
	{"󰃤 ", "/opt/dwmblocks/pacupdate",  3600, 0},         // number of pending updates
	{"", "/opt/dwmblocks/sb-weather 1", 3600, 0},         // WEATHER_LOC1, icon comes from the script
	{"", "/opt/dwmblocks/sb-weather 2", 3600, 0},         // WEATHER_LOC2, drops away when that name is empty
	{"", "/opt/dwmblocks/sb-volume", 30, 10},             // signal 10 = SIGRTMIN+10, sent by the volume keys
	{"󰃭 ", "date '+%b %d (%a) %I:%M%p'", 5, 0},           // calendar icon + clock
};

//sets delimeter between status commands. NULL character ('\0') means no delimeter.
static char delim[] = " | ";
static unsigned int delimLen = 5;
