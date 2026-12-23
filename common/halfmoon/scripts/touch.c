/* Tells the shell what your fingers do on the touchscreen, and whether the
 * laptop is folded into a tablet. It only listens: it opens the touchscreen and
 * the tablet switch, never a keyboard, and it sends nothing anywhere but to the
 * shell, one word at a time:
 *   touch 0|1    a touchscreen is there      switch 0|1   a tablet switch is there
 *   tablet 0|1   folded or not               down         a first finger landed
 *   swipe N left|right|up|down               edge left|right|top|bottom
 */
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <math.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <time.h>
#include <unistd.h>

#define SLOTS 16

/* Distances in millimetres, times in milliseconds. */
#define EDGE 8.0        /* an edge swipe starts this close to the edge */
#define EDGE_TRAVEL 18.0
#define SWIPE_TRAVEL 22.0
#define TWO_TRAVEL 38.0 /* two fingers also scroll and zoom, so ask for more */
#define TWO_TIME 600
#define SETTLE 60       /* all fingers are down for this long */
#define EDGE_TIME 900   /* slower than that is a drag, not a swipe */

struct finger { int down, x, y, fromx, fromy, placed; };
static struct finger fingers[SLOTS];
static int slot, most, spent, broken;
static long began, landed;
static int minx, miny, maxx = 1, maxy = 1;
static double perx = 1, pery = 1;   /* units per millimetre */
static double reach = 1;            /* bigger: longer swipes needed */

static void say(const char *text) { puts(text); fflush(stdout); }

static void reset(void) {
    memset(fingers, 0, sizeof fingers);
    slot = most = spent = broken = 0;
}
/* Called when the screen has told everything about one moment. */
static void moment(long now) {
    int n = 0;
    double dx = 0, dy = 0;
    struct finger *one = NULL;
    for (int i = 0; i < SLOTS; i++) {
        struct finger *f = &fingers[i];
        if (!f->down) continue;
        if (!f->placed) {
            f->fromx = f->x; f->fromy = f->y; f->placed = 1;
            landed = now;
            if (most == 0) { began = now; say("down"); }
        }
        n++;
        one = f;
        dx += (f->x - f->fromx) / perx;
        dy += (f->y - f->fromy) / pery;
    }
    if (n == 0) { most = spent = broken = 0; return; }
    /* A finger more: everyone starts again from here. */
    if (n > most) {
        if (most > 0)
            for (int i = 0; i < SLOTS; i++)
                if (fingers[i].down) { fingers[i].fromx = fingers[i].x; fingers[i].fromy = fingers[i].y; }
        most = n;
        return;
    }
    if (n < most) spent = 1;        /* one was lifted, so it is over */
    if (spent || broken) return;
    dx /= n; dy /= n;
    int across = fabs(dx) > 1.6 * fabs(dy), along = fabs(dy) > 1.6 * fabs(dx);
    if (!across && !along) return;

    if (n == 1) {
        if (now - began > EDGE_TIME) { spent = 1; return; }
        double left = (one->fromx - minx) / perx, right = (maxx - one->fromx) / perx;
        double top = (one->fromy - miny) / pery, bottom = (maxy - one->fromy) / pery;
        double far = EDGE_TRAVEL * reach;
        const char *side = NULL;
        if (across && left < EDGE && dx > far) side = "edge left";
        else if (across && right < EDGE && -dx > far) side = "edge right";
        else if (along && top < EDGE && dy > far) side = "edge top";
        else if (along && bottom < EDGE && -dy > far) side = "edge bottom";
        if (side) { spent = 1; say(side); }
        return;
    }
    if (now - landed < SETTLE) return;
    if (n == 2 && now - landed > TWO_TIME) { spent = 1; return; }
    double travel = (n == 2 ? TWO_TRAVEL : SWIPE_TRAVEL) * reach, same = n == 2 ? 0.75 : 0.4;
    if (fabs(across ? dx : dy) < travel) return;
    /* Every finger goes the same way. Otherwise it is a pinch or a palm. */
    for (int i = 0; i < SLOTS; i++) {
        struct finger *f = &fingers[i];
        if (!f->down) continue;
        double own = across ? (f->x - f->fromx) / perx : (f->y - f->fromy) / pery;
        if (own * (across ? dx : dy) <= 0 || fabs(own) < travel * same) return;
    }
    char line[32];
    snprintf(line, sizeof line, "swipe %d %s", n, across ? (dx < 0 ? "left" : "right") : (dy < 0 ? "up" : "down"));
    spent = 1;
    say(line);
}

static void feed(int type, int code, int value, long now) {
    if (type == EV_SYN && code == SYN_REPORT) { moment(now); return; }
    if (type != EV_ABS) return;
    if (code == ABS_MT_SLOT) { slot = value; return; }
    if (slot < 0 || slot >= SLOTS) return;
    struct finger *f = &fingers[slot];
    if (code == ABS_MT_TRACKING_ID) { f->down = value >= 0; if (value >= 0) f->placed = 0; }
    else if (code == ABS_MT_POSITION_X) f->x = value;
    else if (code == ABS_MT_POSITION_Y) f->y = value;
}

static void size(int x0, int x1, int xres, int y0, int y1, int yres) {
    minx = x0; maxx = x1 > x0 ? x1 : x0 + 1;
    miny = y0; maxy = y1 > y0 ? y1 : y0 + 1;
    /* A screen that does not say how big it is: about that of a small laptop. */
    perx = xres > 0 ? xres : (maxx - minx) / 260.0;
    pery = yres > 0 ? yres : (maxy - miny) / 163.0;
}

#ifdef TEST
/* Made-up events from the input: "type code value time". */
int main(int argc, char **argv) {
    int t, c, v; long now;
    if (argc > 1) reach = atof(argv[1]);
    size(0, 2600, 10, 0, 1630, 10);
    while (scanf("%d %d %d %ld", &t, &c, &v, &now) == 4) feed(t, c, v, now);
    return 0;
}
#else

#define HAS(bits, n) ((bits)[(n) / (8 * sizeof(long))] >> ((n) % (8 * sizeof(long))) & 1UL)
#define WORDS(n) ((n) / (8 * sizeof(long)) + 1)

static int screen = -1, folding = -1;

static void look(void) {
    for (int i = 0; i < 64 && (screen < 0 || folding < 0); i++) {
        char path[32];
        snprintf(path, sizeof path, "/dev/input/event%d", i);
        int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        unsigned long props[WORDS(INPUT_PROP_MAX)] = {0}, abs[WORDS(ABS_MAX)] = {0}, sw[WORDS(SW_MAX)] = {0};
        ioctl(fd, EVIOCGPROP(sizeof props), props);
        ioctl(fd, EVIOCGBIT(EV_ABS, sizeof abs), abs);
        ioctl(fd, EVIOCGBIT(EV_SW, sizeof sw), sw);
        if (screen < 0 && HAS(props, INPUT_PROP_DIRECT) && HAS(abs, ABS_MT_SLOT) && HAS(abs, ABS_MT_POSITION_X)) {
            struct input_absinfo x = {0}, y = {0};
            ioctl(fd, EVIOCGABS(ABS_MT_POSITION_X), &x);
            ioctl(fd, EVIOCGABS(ABS_MT_POSITION_Y), &y);
            size(x.minimum, x.maximum, x.resolution, y.minimum, y.maximum, y.resolution);
            int clock = CLOCK_MONOTONIC;
            ioctl(fd, EVIOCSCLOCKID, &clock);
            reset();
            screen = fd;
            say("touch 1");
        } else if (folding < 0 && HAS(sw, SW_TABLET_MODE)) {
            unsigned long state[WORDS(SW_MAX)] = {0};
            ioctl(fd, EVIOCGSW(sizeof state), state);
            folding = fd;
            say("switch 1");
            say(HAS(state, SW_TABLET_MODE) ? "tablet 1" : "tablet 0");
        } else {
            close(fd);
        }
    }
}

/* After too much at once, the kernel drops events. Wait for all fingers to lift. */
static void recover(void) {
    struct { __u32 code; __s32 values[SLOTS]; } ids = { ABS_MT_TRACKING_ID, {0} };
    for (int i = 0; i < SLOTS; i++) ids.values[i] = -1;
    reset();
    if (ioctl(screen, EVIOCGMTSLOTS(sizeof ids), &ids) >= 0)
        for (int i = 0; i < SLOTS; i++)
            if (ids.values[i] >= 0) { fingers[i].down = fingers[i].placed = 1; most++; broken = 1; }
    struct input_absinfo at;
    if (ioctl(screen, EVIOCGABS(ABS_MT_SLOT), &at) >= 0) slot = at.value;
}

/* Gives 0 when the device is gone, as after some suspends. */
static int empty(int fd) {
    static int skipping;
    struct input_event e[64];
    ssize_t got;
    while ((got = read(fd, e, sizeof e)) > 0) {
        for (size_t i = 0; i < got / sizeof *e; i++) {
            if (fd == folding) {
                if (e[i].type == EV_SW && e[i].code == SW_TABLET_MODE) say(e[i].value ? "tablet 1" : "tablet 0");
            } else if (e[i].type == EV_SYN && e[i].code == SYN_DROPPED) {
                skipping = 1;
            } else if (skipping) {
                if (e[i].type == EV_SYN && e[i].code == SYN_REPORT) { skipping = 0; recover(); }
            } else {
                feed(e[i].type, e[i].code, e[i].value, e[i].input_event_sec * 1000L + e[i].input_event_usec / 1000);
            }
        }
    }
    return got < 0 && (errno == EAGAIN || errno == EINTR);
}

int main(int argc, char **argv) {
    prctl(PR_SET_PDEATHSIG, SIGTERM);   /* ends with the shell */
    if (argc > 1 && atof(argv[1]) > 0) reach = atof(argv[1]);
    look();
    if (screen < 0) say("touch 0");
    if (folding < 0) say("switch 0");
    for (;;) {
        struct pollfd p[2] = { { screen, POLLIN, 0 }, { folding, POLLIN, 0 } };
        int n = poll(p, 2, screen < 0 || folding < 0 ? 5000 : -1);
        if (n < 0 && errno != EINTR) return 1;
        if (n <= 0) { look(); continue; }
        if (screen >= 0 && p[0].revents && !empty(screen)) { close(screen); screen = -1; reset(); say("touch 0"); sleep(1); }
        if (folding >= 0 && p[1].revents && !empty(folding)) { close(folding); folding = -1; say("switch 0"); sleep(1); }
    }
}
#endif
