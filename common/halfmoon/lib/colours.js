.pragma library
// The shell's palette for other programs. A terminal needs more colours than the
// shell has: a red that says error, a green that says added. They are made here to
// suit the palette: the same softness, all equally bright, and each one readable.

function rgb(c) {
    // The shell's own colour, or its name in text.
    if (typeof c === "object" && c !== null && c.r !== undefined)
        return [c.r, c.g, c.b];
    const h = String(c).replace("#", "").slice(-6);
    return [0, 2, 4].map(i => parseInt(h.substr(i, 2), 16) / 255);
}
function hex(c) { return "#" + c.map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join(""); }
function linear(v) { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
function gamma(v) { return v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055; }
function mix(a, b, part) {
    const x = rgb(a), y = rgb(b);
    return hex(x.map((v, i) => v + (y[i] - v) * part));
}
function light(c) { const l = rgb(c).map(linear); return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]; }
function contrast(a, b) {
    const x = light(a), y = light(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

// Oklab: there, two colours with the same lightness also look equally bright.
function toLab(c) {
    const l = rgb(c).map(linear);
    const m = [0.4122214708 * l[0] + 0.5363325363 * l[1] + 0.0514459929 * l[2],
        0.2119034982 * l[0] + 0.6806995451 * l[1] + 0.1073969566 * l[2],
        0.0883024619 * l[0] + 0.2817188376 * l[1] + 0.6299787005 * l[2]].map(Math.cbrt);
    return [0.2104542553 * m[0] + 0.793617785 * m[1] - 0.0040720468 * m[2],
        1.9779984951 * m[0] - 2.428592205 * m[1] + 0.4505937099 * m[2],
        0.0259040371 * m[0] + 0.7827717662 * m[1] - 0.808675766 * m[2]];
}
function fromLab(L, a, b) {
    const l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3);
    const m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3);
    const s = Math.pow(L - 0.0894841775 * a - 1.291485548 * b, 3);
    return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s];
}
// The hue in degrees, as strong as the screen can show it.
function tone(L, strength, hue) {
    const h = hue * Math.PI / 180;
    for (let c = strength; c > 0; c -= 0.005) {
        const v = fromLab(L, c * Math.cos(h), c * Math.sin(h));
        if (v.every(x => x >= -0.0005 && x <= 1.0005))
            return hex(v.map(x => gamma(Math.max(0, x))));
    }
    return hex([L, L, L]);
}

const HUES = { red: 24, green: 145, yellow: 85, blue: 252, magenta: 335, cyan: 200, orange: 52, purple: 300, mint: 168 };
// p is a palette of Theme.qml. Gives the colours by name.
function terminal(p) {
    const back = hex(rgb(p.panel));
    const a = toLab(p.accent);
    const lean = Math.atan2(a[2], a[1]) * 180 / Math.PI;
    const soft = Math.min(1, Math.sqrt(a[1] * a[1] + a[2] * a[2]) / 0.06);
    const strength = 0.085 + 0.02 * soft;
    const out = {
        back: back, deep: hex(rgb(p.deep)), raised: hex(rgb(p.raised)), pill: hex(rgb(p.pill)), text: hex(rgb(p.text)), dim: hex(rgb(p.dim)),
        accent: hex(rgb(p.accent)), ink: hex(rgb(p.ink)), second: hex(rgb(p.second)), warn: hex(rgb(p.warn)),
        selection: mix(p.panel, p.accent, 0.26), black: hex(rgb(p.raised)), white: mix(p.dim, p.text, 0.45), brightWhite: hex(rgb(p.text)),
        grey: hex(rgb(p.off))
    };
    // Comments and suggestions are written in this one.
    for (let i = 0; i < 20 && contrast(out.grey, back) < 3.8; i++)
        out.grey = mix(out.grey, p.text, 0.06);
    for (const name of Object.keys(HUES)) {
        // A little towards the palette, never so far that red stops being red.
        const away = ((lean - HUES[name] + 540) % 360) - 180;
        const hue = HUES[name] + Math.max(-9, Math.min(9, away * 0.15)) * soft;
        out[name] = tone(0.75, strength, hue);
        out["bright" + name[0].toUpperCase() + name.slice(1)] = tone(0.83, strength, hue);
    }
    return out;
}

function kitty(p) {
    const c = terminal(p);
    const lines = [
        ["foreground", c.text], ["background", c.back], ["selection_foreground", c.text], ["selection_background", c.selection],
        ["cursor", c.accent], ["cursor_text_color", c.ink], ["url_color", c.second],
        ["active_border_color", c.accent], ["inactive_border_color", c.raised], ["bell_border_color", c.warn],
        ["active_tab_foreground", c.ink], ["active_tab_background", c.accent], ["inactive_tab_foreground", c.dim], ["inactive_tab_background", c.pill],
        ["tab_bar_background", c.deep],
        ["mark1_foreground", c.ink], ["mark1_background", c.accent], ["mark2_foreground", c.ink], ["mark2_background", c.second],
        ["mark3_foreground", c.ink], ["mark3_background", c.warn]
    ];
    ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white", "grey", "brightRed", "brightGreen", "brightYellow", "brightBlue",
        "brightMagenta", "brightCyan", "brightWhite"].forEach((name, i) => lines.push(["color" + i, c[name]]));
    return "# Written by halfmoon whenever its colours change. Changes here are lost.\n" + lines.map(l => l[0] + " " + l[1]).join("\n") + "\n";
}

// For Neovim, which needs a few backgrounds as well.
function nvim(p) {
    const c = terminal(p);
    const over = (name, part) => mix(c.back, c[name], part);
    const out = Object.assign({}, c, {
        removed: over("red", 0.2), removedStrong: over("red", 0.34), added: over("green", 0.2), addedStrong: over("green", 0.34),
        found: over("yellow", 0.3), foundNow: over("orange", 0.48)
    });
    return JSON.stringify(out, null, 1) + "\n";
}
