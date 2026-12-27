.pragma library

// The tone curve and the scales of the mixer. Tested without the shell.
const LOW = 40, HIGH = 20000;          // the same ends as in scripts/hear.c
const FLOOR = -60;                     // the bottom of the graph, in decibels
const MOST = 12;                       // how far a knob goes, both ways
const NOTES = [60, 150, 400, 1000, 2500, 6000, 14000];     // one knob each
const MARKS = [[50, "50"], [100, "100"], [250, "250"], [500, "500"], [1000, "1k"], [2000, "2k"], [5000, "5k"], [10000, "10k"]];
const PRESETS = { "Flat": [0, 0, 0, 0, 0, 0, 0], "Warm": [4, 3, 1, 0, -1, -2, -3], "Voices": [-5, -2, 1, 4, 5, 2, -1], "Late at night": [-8, -5, 0, 2, 2, 0, -3] };
// The filters in lib/tone.conf, one for each knob.
const BANDS = [["low", 95, 0.7071], ["peak", 150, 1], ["peak", 400, 1], ["peak", 1000, 1], ["peak", 2500, 1], ["peak", 6000, 1], ["high", 9000, 0.7071]];

// Where a note sits, from 0 on the left to 1 on the right, and back.
function place(note) { return Math.log(note / LOW) / Math.log(HIGH / LOW); }
function noteAt(x) { return LOW * Math.pow(HIGH / LOW, x); }

// What one filter does to one note, in decibels. The same sums as in PipeWire.
function response(band, gain, note) {
    const [kind, centre, q] = band;
    const w = 2 * Math.PI * centre / 48000, c = Math.cos(w), al = Math.sin(w) / (2 * q), A = Math.pow(10, gain / 40), r = 2 * Math.sqrt(A) * al;
    const s = kind === "high" ? -1 : 1;
    const [b, a] = kind === "peak"
        ? [[1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A]]
        : [[A * ((A + 1) - s * (A - 1) * c + r), s * 2 * A * ((A - 1) - s * (A + 1) * c), A * ((A + 1) - s * (A - 1) * c - r)],
           [(A + 1) + s * (A - 1) * c + r, -s * 2 * ((A - 1) + s * (A + 1) * c), (A + 1) + s * (A - 1) * c - r]];
    const p = 2 * Math.PI * note / 48000;
    const size = k => Math.pow(k[0] + k[1] * Math.cos(p) + k[2] * Math.cos(2 * p), 2) + Math.pow(k[1] * Math.sin(p) + k[2] * Math.sin(2 * p), 2);
    return 10 * Math.log10(size(b) / size(a));
}
function heard(gains, note) { return BANDS.reduce((sum, b, i) => sum + (gains[i] ? response(b, gains[i], note) : 0), 0); }

// Neighbouring filters add up, so each one is set such that the curve passes
// exactly through the knobs.
function solve(rows, wanted) {
    const m = rows.map((r, i) => r.concat(wanted[i])), n = m.length;
    for (let i = 0; i < n; i++) {
        let best = i;
        for (let j = i + 1; j < n; j++)
            if (Math.abs(m[j][i]) > Math.abs(m[best][i])) best = j;
        [m[i], m[best]] = [m[best], m[i]];
        for (let j = 0; j < n; j++)
            if (j !== i) {
                const f = m[j][i] / m[i][i];
                for (let k = i; k <= n; k++) m[j][k] -= f * m[i][k];
            }
    }
    return m.map((r, i) => r[n] / r[i]);
}
function gainsFor(tone) {
    if (!tone.some(v => v))
        return BANDS.map(() => 0);
    const pull = NOTES.map(n => BANDS.map(b => response(b, 6, n) / 6));
    let gains = solve(pull, tone);
    for (let i = 0; i < 12; i++) {
        const off = solve(pull, NOTES.map((n, k) => tone[k] - heard(gains, n)));
        gains = gains.map((g, k) => Math.max(-30, Math.min(30, g + off[k])));
    }
    return gains;
}
// How much everything is lowered first, so a raised note cannot distort.
function room(gains) {
    let top = 0;
    for (let i = 0; i <= 80; i++) top = Math.max(top, heard(gains, noteAt(i / 80)));
    return top;
}
// The words for pw-cli.
function controls(tone) {
    const gains = gainsFor(tone);
    return "{ params = [ \"room:Gain\" " + (-room(gains)).toFixed(2) + " " + gains.map((g, i) => "\"tone" + (i + 1) + ":Gain\" " + g.toFixed(2)).join(" ") + " ] }";
}
function clean(tone) { return NOTES.map((n, i) => Math.max(-MOST, Math.min(MOST, Math.round(Number((tone || [])[i]) || 0)))); }

// Heights in the graph. The tone has the upper part for itself: 0 is at 30%.
function drop(db) { return Math.max(0, Math.min(1, db / FLOOR)); }
function lift(v) { return 0.3 - v * 0.27 / MOST; }
// A soft line through evenly spread heights from 0 (top) to 1.
function line(heights, width, height) {
    const n = heights.length;
    if (n < 2)
        return "";
    const x = i => (width * i / (n - 1)).toFixed(1), y = v => (v * height).toFixed(1);
    let s = "M0 " + y(heights[0]);
    for (let i = 1; i < n - 1; i++)
        s += "Q" + x(i) + " " + y(heights[i]) + " " + x(i + 0.5) + " " + y((heights[i] + heights[i + 1]) / 2);
    return s + "L" + x(n - 1) + " " + y(heights[n - 1]);
}

// A volume in decibels, as PipeWire counts it, and with its sign.
function volume(v) { return v <= 0.001 ? "Off" : signed(Math.round(60 * Math.log10(v))).replace("+", "") + " dB"; }
function signed(v) { return v > 0 ? "+" + v : v < 0 ? "−" + -v : "0"; }
