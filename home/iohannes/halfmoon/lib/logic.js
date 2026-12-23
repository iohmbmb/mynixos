.pragma library

// ---- Calculator -----------------------------------------------------------
function isSum(text) {
    return /^[\d\s().+*\/-]+$/.test(text) && /[\d)]\s*[-+*\/]\s*[\d(-]/.test(text);
}
function sum(text) {
    const t = text.replace(/\s/g, "").match(/\d+\.?\d*|\.\d+|[-+*\/()]/g) || [];
    let i = 0;
    function atom() {
        if (t[i] === "-") { i++; return -atom(); }
        if (t[i] === "(") { i++; const v = add(); i++; return v; }
        return parseFloat(t[i++]);
    }
    function mul() {
        let v = atom();
        while (t[i] === "*" || t[i] === "/")
            v = t[i++] === "*" ? v * atom() : v / atom();
        return v;
    }
    function add() {
        let v = mul();
        while (t[i] === "+" || t[i] === "-")
            v = t[i++] === "+" ? v + mul() : v - mul();
        return v;
    }
    const v = add();
    return isFinite(v) && i >= t.length ? String(Math.round(v * 1e6) / 1e6) : "";
}

// ---- Search ---------------------------------------------------------------
// Higher is better, 0 means no match.
function score(name, extra, query) {
    const q = query.trim().toLowerCase();
    if (!q) return 1;
    const n = name.toLowerCase();
    if (n === q) return 100;
    if (n.startsWith(q)) return 80;
    if (n.split(/[\s_-]+/).some(w => w.startsWith(q))) return 60;
    if (n.includes(q)) return 40;
    if (extra.toLowerCase().includes(q)) return 20;
    let k = 0;
    for (const c of n) if (c === q[k]) k++;
    return k === q.length && q.length > 2 ? 10 : 0;
}

// ---- nmcli ----------------------------------------------------------------
// Fields are split by ":" and real colons are escaped as "\:".
function fields(line) {
    return line.replace(/\\:/g, "\u0000").split(":").map(f => f.replace(/\u0000/g, ":").replace(/\\\\/g, "\\"));
}

// ---- Processes ------------------------------------------------------------
// text is every /proc/PID/stat. Returns ticks and memory grouped by name.
function processes(text) {
    const out = {};
    for (const line of text.split("\n")) {
        const m = line.match(/^(\d+) \((.*)\) \S (.+)$/);
        if (!m) continue;
        const f = m[3].split(" ");
        const rss = Number(f[20]) * 4096;
        if (!(rss > 0)) continue; // kernel threads
        const p = out[m[2]] || (out[m[2]] = { name: m[2], pids: [], ticks: 0, memory: 0 });
        p.pids.push(Number(m[1]));
        p.ticks += Number(f[10]) + Number(f[11]);
        p.memory += rss;
    }
    return out;
}

// ---- Calendar feeds (.ics) ------------------------------------------------
function key(d) { return d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate(); }
function parseDate(v) {
    const m = v.match(/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)?(Z)?)?$/);
    if (!m) return null;
    const n = m.slice(1, 7).map(x => Number(x || 0));
    return m[7] ? new Date(Date.UTC(n[0], n[1] - 1, n[2], n[3], n[4], n[5]))
                : new Date(n[0], n[1] - 1, n[2], n[3], n[4], n[5]);
}
function unescape_(s) {
    return s.replace(/\\n/gi, " ").replace(/\\([,;\\])/g, "$1");
}
// Lists every event between two dates as { day, time, title }.
function parseIcs(text, from, to) {
    const lines = text.replace(/\r?\n[ \t]/g, "").split(/\r?\n/);
    const events = [];
    let e = null;
    let nested = 0;
    for (const line of lines) {
        const c = line.indexOf(":");
        if (c < 0) continue;
        // A quoted parameter may hold a colon.
        const m = line.match(/^([A-Za-z-]+)((?:;[^=]+=(?:"[^"]*"|[^;:"]*))*):(.*)$/);
        if (!m) continue;
        const name = m[1].toUpperCase(), value = m[3];
        if (name === "BEGIN") {
            if (value === "VEVENT") { e = { skip: {} }; nested = 0; }
            else if (e) nested++;
            continue;
        }
        if (name === "END") {
            if (value === "VEVENT") { if (e && e.start) events.push(e); e = null; }
            else if (e) nested--;
            continue;
        }
        if (!e || nested > 0) continue;
        if (name === "SUMMARY") e.title = unescape_(value);
        else if (name === "UID") e.uid = value;
        else if (name === "STATUS") e.status = value;
        else if (name === "RRULE") e.rule = value;
        else if (name === "RECURRENCE-ID") e.replaces = parseDate(value);
        else if (name === "DTSTART") { e.start = parseDate(value); e.allDay = value.length === 8; }
        else if (name === "DTEND") e.end = parseDate(value);
        else if (name === "EXDATE") for (const v of value.split(",")) { const d = parseDate(v); if (d) e.skip[key(d)] = true; }
    }
    // An edited occurrence replaces the original one.
    for (const x of events) if (x.replaces)
        for (const y of events) if (y.uid === x.uid && y.rule) y.skip[key(x.replaces)] = true;

    const out = [];
    function emit(e, d) {
        // All-day events may span several days. DTEND is exclusive.
        const days = e.allDay && e.end ? Math.max(1, Math.round((e.end - e.start) / 864e5)) : 1;
        for (let i = 0; i < Math.min(days, 60); i++) {
            const x = new Date(d.getFullYear(), d.getMonth(), d.getDate() + i, d.getHours(), d.getMinutes());
            if (x >= from && x < to)
                out.push({ day: key(x), minutes: e.allDay ? -1 : x.getHours() * 60 + x.getMinutes(), title: e.title || "Untitled" });
        }
    }
    for (const e of events) {
        if (e.status === "CANCELLED") continue;
        if (!e.rule) { emit(e, e.start); continue; }
        const r = {};
        for (const p of e.rule.split(";")) { const kv = p.split("="); r[kv[0]] = kv[1]; }
        const step = Math.max(1, Number(r.INTERVAL || 1));
        const until = r.UNTIL ? parseDate(r.UNTIL) : null;
        if (until && r.UNTIL.length === 8) until.setHours(23, 59, 59);
        let left = r.COUNT ? Number(r.COUNT) : Infinity;
        const names = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"];
        const by = r.BYDAY ? r.BYDAY.split(",") : null;
        const s = e.start;
        const at = (y, m, d) => new Date(y, m, d, s.getHours(), s.getMinutes());
        for (let n = 0; n < 6000 && left > 0; n += 1) {
            const k = n * step;
            let days = [];
            if (r.FREQ === "DAILY") {
                const d = at(s.getFullYear(), s.getMonth(), s.getDate() + k);
                if (!by || by.includes(names[d.getDay()])) days = [d];
            } else if (r.FREQ === "WEEKLY") {
                const monday = s.getDate() - (s.getDay() + 6) % 7;
                days = (by || [names[s.getDay()]]).map(x => (names.indexOf(x.slice(-2)) + 6) % 7).sort((a, b) => a - b)
                    .map(o => at(s.getFullYear(), s.getMonth(), monday + 7 * k + o));
            } else if (r.FREQ === "MONTHLY") {
                const y = s.getFullYear(), mo = s.getMonth() + k;
                if (by && /^-?\d/.test(by[0])) {
                    const nth = parseInt(by[0]), wd = names.indexOf(by[0].slice(-2));
                    if (nth > 0) { const f = new Date(y, mo, 1); days = [at(y, mo, 1 + (wd - f.getDay() + 7) % 7 + 7 * (nth - 1))]; }
                    else { const l = new Date(y, mo + 1, 0); days = [at(y, mo, l.getDate() - (l.getDay() - wd + 7) % 7 + 7 * (nth + 1))]; }
                } else {
                    const dom = r.BYMONTHDAY ? parseInt(r.BYMONTHDAY) : s.getDate();
                    const len = new Date(y, mo + 1, 0).getDate();
                    const day = dom < 0 ? len + 1 + dom : dom;
                    if (day <= len) days = [at(y, mo, day)];
                }
            } else if (r.FREQ === "YEARLY") {
                const d = at(s.getFullYear() + k, s.getMonth(), s.getDate());
                if (d.getMonth() === s.getMonth()) days = [d];
            } else { emit(e, s); break; }
            let past = false;
            for (const d of days) {
                if (d < s) continue;
                if (until && d > until || left <= 0) { past = true; break; }
                left--;
                if (d >= to) { past = true; break; }
                if (!e.skip[key(d)]) emit(e, d);
            }
            if (past) break;
        }
    }
    return out;
}

// "photo 2" before "photo 10".
function natural(a, b) {
    const x = a.toLowerCase().match(/\d+|\D+/g) || [];
    const y = b.toLowerCase().match(/\d+|\D+/g) || [];
    for (let i = 0; i < Math.min(x.length, y.length); i++) {
        if (x[i] === y[i])
            continue;
        const both = /^\d/.test(x[i]) && /^\d/.test(y[i]);
        const d = both ? Number(x[i]) - Number(y[i]) : x[i].localeCompare(y[i]);
        if (d !== 0)
            return d;
    }
    return x.length - y.length || (a < b ? -1 : a > b ? 1 : 0);
}

function size(bytes) {
    const units = ["B", "KB", "MB", "GB", "TB"];
    let i = 0;
    while (bytes >= 1000 && i < units.length - 1) {
        bytes /= 1000;
        i++;
    }
    return (i > 0 && bytes < 10 ? bytes.toFixed(1) : Math.round(bytes)) + " " + units[i];
}

// Which icon a file gets, from the end of its name.
function kind(name) {
    const end = name.includes(".") ? name.split(".").pop().toLowerCase() : "";
    const is = list => list.split(" ").includes(end);
    if (is("png jpg jpeg webp gif bmp svg avif heic tif tiff ico")) return "image";
    if (is("mp4 mkv webm mov avi m4v")) return "play";
    if (is("mp3 flac ogg opus wav m4a aac")) return "music";
    if (is("zip tar gz xz zst bz2 7z rar iso")) return "clip";
    if (is("sh py js ts qml nix lua c cpp h hpp cs rs go java json toml yaml yml css html xml conf")) return "term";
    return "note";
}

// file:// address of a path, with every odd character made safe.
function address(path) {
    return "file://" + path.split("/").map(p => encodeURIComponent(p)).join("/");
}

// Blocks printed by "nmcli device show": one object per device.
function devices(rows) {
    const out = [];
    for (const r of rows) {
        const key = r[0].replace(/\[\d+\]$/, "");
        const value = r.slice(1).join(":");
        if (key === "GENERAL.DEVICE")
            out.push({ device: value, dns: [] });
        const d = out[out.length - 1];
        if (!d || value === "" || value === "--")
            continue;
        if (key === "GENERAL.TYPE") d.type = value;
        else if (key === "GENERAL.STATE") d.state = parseInt(value);
        else if (key === "GENERAL.CONNECTION") d.connection = value;
        else if (key === "GENERAL.HWADDR") d.mac = value;
        else if (key === "CAPABILITIES.SPEED") d.speed = value;
        else if (key === "IP4.ADDRESS" && !d.address) d.address = value.split("/")[0];
        else if (key === "IP4.GATEWAY") d.gateway = value;
        else if (key === "IP4.DNS") d.dns.push(value);
    }
    return out;
}
