.pragma library

// When the warm light is on. Times are minutes of the day. Tested without the shell.
const DAY = 1440;
function wrap(m) { return ((Math.round(m) % DAY) + DAY) % DAY; }
function inside(now, from, to) { return wrap(now - from) < wrap(to - from); }
function ease(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
// How far it has come, from 0 to 1. It grows from the start and is gone at the end.
function level(now, from, to, over) {
    const x = wrap(now - from), long = wrap(to - from);
    if (x >= long)
        return 0;
    const f = Math.min(over, long / 2);
    return f <= 0 ? 1 : Math.min(ease(x / f), ease((long - x) / f));
}
// Sunset and sunrise in this place, by the usual formulas of NOAA. Null where the
// sun does not set or rise that day.
function sun(date, latitude, longitude) {
    const rad = Math.PI / 180;
    const noon = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12);
    const century = (noon.getTime() / 86400000 + 2440587.5 - 2451545) / 36525;
    const l = (280.46646 + century * 36000.76983) % 360, m = 357.52911 + century * 35999.05029;
    const e = 0.016708634 - century * 0.000042037;
    const c = Math.sin(m * rad) * (1.914602 - century * 0.004817) + Math.sin(2 * m * rad) * 0.019993 + Math.sin(3 * m * rad) * 0.000289;
    const seen = l + c - 0.00569 - 0.00478 * Math.sin((125.04 - 1934.136 * century) * rad);
    const tilt = 23.439291 - 0.0130042 * century + 0.00256 * Math.cos((125.04 - 1934.136 * century) * rad);
    const down = Math.asin(Math.sin(tilt * rad) * Math.sin(seen * rad));
    const y = Math.pow(Math.tan(tilt * rad / 2), 2);
    const off = 4 / rad * (y * Math.sin(2 * l * rad) - 2 * e * Math.sin(m * rad) + 4 * e * y * Math.sin(m * rad) * Math.cos(2 * l * rad)
        - 0.5 * y * y * Math.sin(4 * l * rad) - 1.25 * e * e * Math.sin(2 * m * rad));
    const cos = Math.cos(90.833 * rad) / (Math.cos(latitude * rad) * Math.cos(down)) - Math.tan(latitude * rad) * Math.tan(down);
    if (!(cos >= -1 && cos <= 1))
        return null;
    const middle = 720 - 4 * longitude - off - noon.getTimezoneOffset(), half = Math.acos(cos) / rad * 4;
    return { set: wrap(middle + half), rise: wrap(middle - half) };
}
function label(m, full) {
    m = wrap(m);
    const h = Math.floor(m / 60), rest = String(m % 60).padStart(2, "0");
    return full ? String(h).padStart(2, "0") + ":" + rest : (h % 12 || 12) + ":" + rest + (h < 12 ? " AM" : " PM");
}
// The graph runs from noon to noon, so the night is in the middle.
function place(m) { return wrap(m - 720) / DAY; }
function timeAt(x) { return wrap(Math.round((720 + Math.max(0, Math.min(1, x)) * DAY) / 15) * 15); }
// The curve over a width, resting on `low` and rising to `high`.
function path(from, to, over, width, low, high) {
    const a = place(from) * width, b = place(to) * width, f = Math.min(over / DAY * width, (b - a) / 2);
    let s = "M0 " + low;
    if (b > a) {
        const p = [], n = f > 0 ? 12 : 1;
        for (let i = 0; i <= n; i++) p.push([a + f * i / n, ease(i / n)]);
        for (let i = n; i >= 0; i--) p.push([b - f * i / n, ease(i / n)]);
        s += p.map(q => "L" + q[0].toFixed(1) + " " + (low + (high - low) * q[1]).toFixed(1)).join("");
    }
    return s + "L" + width + " " + low;
}
