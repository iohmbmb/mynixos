/* The moving curves of the mixer. Listens to one sound through pw-record and
 * splits it into notes, from low to high. It prints one line 25 times a second:
 * BANDS numbers, each in tenths of a decibel below full loudness (0 is the
 * loudest, 900 is silence). Nothing is kept or written anywhere.
 *   halfmoon-hear SERIAL output|other */
#include <complex.h>
#include <math.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <unistd.h>

#define RATE 48000
#define SIZE 4096          /* how much sound each picture looks at: 85 ms */
#define STEP (RATE / 25)
#define BANDS 64
#define LOW 40.0           /* the same ends as in lib/tone.js */
#define HIGH 20000.0
#define SILENCE -90.0
#define FALL 1.6           /* decibels a curve sinks per picture, so the eye can follow */

static float ring[SIZE], window[SIZE];
static int at;
static double level[BANDS];

static void fourier(float complex *a) {
    for (int i = 1, j = 0; i < SIZE; i++) {
        int bit = SIZE >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) { float complex t = a[i]; a[i] = a[j]; a[j] = t; }
    }
    for (int n = 2; n <= SIZE; n <<= 1) {
        float complex turn = cexpf(-2 * (float)M_PI * I / n);
        for (int i = 0; i < SIZE; i += n) {
            float complex w = 1;
            for (int k = 0; k < n / 2; k++, w *= turn) {
                float complex u = a[i + k], v = a[i + k + n / 2] * w;
                a[i + k] = u + v;
                a[i + k + n / 2] = u - v;
            }
        }
    }
}

/* Returns whether there is anything to see. */
static int picture(void) {
    static float complex a[SIZE];
    static double power[SIZE / 2 + 1];
    int any = 0;
    for (int i = 0; i < SIZE; i++) a[i] = ring[(at + i) % SIZE] * window[i];
    fourier(a);
    /* A full loudness tone reads 0 dB. */
    for (int i = 0; i <= SIZE / 2; i++) {
        double m = cabsf(a[i]) * 4.0 / SIZE;
        power[i] = m * m;
    }
    for (int b = 0; b < BANDS; b++) {
        double from = LOW * pow(HIGH / LOW, (double)b / BANDS) * SIZE / RATE;
        double to = LOW * pow(HIGH / LOW, (b + 1.0) / BANDS) * SIZE / RATE;
        double sum = 0;
        if (to - from < 1.5) {
            /* Low notes: narrower than what can be told apart, so in between. */
            double x = (from + to) / 2;
            int i = (int)x;
            sum = power[i] * (i + 1 - x) + power[i + 1] * (x - i);
        } else {
            /* 1.5: the window spreads each tone over its neighbours. */
            for (int i = (int)ceil(from); i < to && i <= SIZE / 2; i++) sum += power[i] / 1.5;
        }
        double now = sum > 1e-9 ? 10 * log10(sum) : SILENCE;
        level[b] = fmin(0, fmax(now, fmax(SILENCE, level[b] - FALL)));
        any |= level[b] > SILENCE;
    }
    return any;
}

static int show(void) {
    char line[BANDS * 5 + 2];
    int n = 0;
    for (int b = 0; b < BANDS; b++)
        n += snprintf(line + n, sizeof line - n, b ? " %d" : "%d", (int)lrint(-level[b] * 10));
    line[n++] = '\n';
    return write(1, line, n) == n;
}

static int listen_to(const char *serial, int output) {
    int ends[2];
    char properties[512];
    /* It must never fall back to another sound, such as the microphone. */
    snprintf(properties, sizeof properties,
        "{\"node.name\":\"halfmoon-hear\",\"application.name\":\"Halfmoon\",\"media.name\":\"Mixer curve\","
        "\"stream.monitor\":true,\"stream.capture.sink\":%s,\"node.dont-fallback\":true,\"node.dont-reconnect\":true,"
        "\"state.restore-props\":false,\"state.restore-target\":false}", output ? "true" : "false");
    if (pipe(ends)) return -1;
    pid_t parent = getpid(), child = fork();
    if (child < 0) return -1;
    if (child == 0) {
        prctl(PR_SET_PDEATHSIG, SIGTERM);
        if (getppid() != parent) _exit(0);
        dup2(ends[1], 1);
        close(ends[0]);
        close(ends[1]);
        execlp("pw-record", "pw-record", "--target", serial, "--raw", "--format", "f32", "--rate", "48000",
            "--channels", "1", "--latency", "20ms", "-P", properties, "-", (char *)NULL);
        _exit(127);
    }
    close(ends[1]);
    return ends[0];
}

int main(int argc, char **argv) {
    if (argc != 3 || !*argv[1] || strspn(argv[1], "0123456789") != strlen(argv[1])) {
        fprintf(stderr, "usage: halfmoon-hear SERIAL output|other\n");
        return 2;
    }
    prctl(PR_SET_PDEATHSIG, SIGTERM);
    int in = listen_to(argv[1], strcmp(argv[2], "output") == 0);
    if (in < 0) return 1;
    for (int i = 0; i < SIZE; i++) window[i] = 0.5f - 0.5f * cosf(2 * (float)M_PI * i / SIZE);
    for (int b = 0; b < BANDS; b++) level[b] = SILENCE;

    static char bytes[STEP * 4];
    int have = 0, fresh = 0, seen = 1;
    for (;;) {
        struct pollfd wait = { in, POLLIN, 0 };
        int ready = poll(&wait, 1, 60);
        if (ready < 0) return 1;
        if (ready == 0) {
            /* A paused app sends nothing at all. Its curve sinks. */
            for (int i = 0; i < STEP; i++, at = (at + 1) % SIZE) ring[at] = 0;
            fresh = STEP;
        } else {
            ssize_t got = read(in, bytes + have, sizeof bytes - have);
            if (got <= 0) return 0;
            have += got;
            int count = have / 4;
            for (int i = 0; i < count; i++, at = (at + 1) % SIZE) {
                memcpy(&ring[at], bytes + i * 4, 4);
                if (!isfinite(ring[at])) ring[at] = 0;
            }
            memmove(bytes, bytes + count * 4, have - count * 4);
            have -= count * 4;
            fresh += count;
        }
        if (fresh < STEP) continue;
        fresh = 0;
        int any = picture();
        if ((any || seen) && !show()) return 0;
        seen = any;
    }
}
