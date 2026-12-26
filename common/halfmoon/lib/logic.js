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
    const out = [];
    for (const line of text.split("\n")) {
        const m = line.match(/^(\d+) \((.*)\) (\S) (.+)$/);
        if (!m || m[3] === "Z") continue;
        const f = m[4].split(" ");
        const rss = Number(f[20]) * 4096;
        if (!(rss > 0)) continue; // kernel threads
        out.push({ pid: Number(m[1]), comm: m[2], start: f[18], ticks: Number(f[10]) + Number(f[11]), memory: rss / 1073741824, cpu: 0 });
    }
    return out;
}
// The user and command of each, from "U user /proc/1" and "/proc/1/cmdline:word".
function processAbout(text) {
    const out = {};
    const at = pid => out[pid] || (out[pid] = { user: "", command: "" });
    for (const line of text.split("\n")) {
        let m = line.match(/^U (\S+) \/proc\/(\d+)$/);
        if (m) {
            at(m[2]).user = m[1];
        } else if ((m = line.match(/^\/proc\/(\d+)\/cmdline:(.*)$/))) {
            const p = at(m[1]);
            if (p.command.length < 400)
                p.command += (p.command ? " " : "") + m[2];
        }
    }
    return out;
}
// Linux cuts names at 15 letters, and NixOS calls many of them ".name-wrapped".
function processName(comm, command) {
    let name = comm;
    if (comm.length === 15 && command) {
        const whole = command.split(" ")[0].split("/").pop();
        if (whole.indexOf(comm) === 0)
            name = whole;
    }
    const m = name.match(/^\.(.+?)-w(r(a(p(p(e(d_*)?)?)?)?)?)?$/);
    return m ? m[1] : name;
}
function processGroups(list, about) {
    const out = {};
    for (const p of list) {
        const a = about[p.pid] || { user: "", command: "" };
        p.command = a.command || p.comm;
        p.user = a.user;
        p.name = processName(p.comm, a.command);
        const g = out[p.name] || (out[p.name] = { name: p.name, procs: [], cpu: 0, memory: 0 });
        g.procs.push(p);
        g.cpu += p.cpu;
        g.memory += p.memory;
    }
    return out;
}
// The rows to show: programs, and under an opened one its processes. A search
// looks in names, commands, users and numbers. Every word has to be found.
function processRows(groups, order, search, open) {
    const words = search.toLowerCase().split(/\s+/).filter(w => w !== "");
    const rows = [];
    for (const name of order) {
        const g = groups[name];
        if (!g)
            continue;
        const byName = words.every(w => name.toLowerCase().includes(w));
        const hits = byName ? g.procs : g.procs.filter(p => {
            const all = (name + " " + p.command + " " + p.user).toLowerCase();
            return words.every(w => all.includes(w) || String(p.pid) === w);
        });
        if (hits.length === 0)
            continue;
        const some = hits.length < g.procs.length;
        const shown = open === name || some;
        // Ending a row ends what it shows: the whole program, or only what was found.
        rows.push({ id: "g" + name + (some ? "?" + hits.map(p => p.pid).join() : ""), group: name, name: name, child: false, count: hits.length, open: shown, procs: hits, user: hits[0].user,
            cpu: hits.reduce((s, p) => s + p.cpu, 0), memory: hits.reduce((s, p) => s + p.memory, 0) });
        if (shown)
            for (const p of hits.slice().sort((a, b) => b.cpu - a.cpu || b.memory - a.memory).slice(0, 60))
                rows.push({ id: "p" + p.pid, group: name, name: name + " " + p.pid, child: true, count: 1, open: false, procs: [p], user: p.user, command: p.command, cpu: p.cpu, memory: p.memory });
        if (rows.length > 250)
            break;
    }
    return rows;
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
        // One with times that lasts a day or more counts as all day too.
        const long = !e.allDay && e.end && e.end - e.start >= 864e5;
        const whole = e.allDay || long;
        const days = whole && e.end ? Math.max(1, Math.round((e.end - e.start) / 864e5)) : 1;
        for (let i = 0; i < Math.min(days, 75); i++) {
            const x = new Date(d.getFullYear(), d.getMonth(), d.getDate() + i, d.getHours(), d.getMinutes());
            if (x >= from && x < to)
                out.push({ day: key(x), minutes: whole ? -1 : x.getHours() * 60 + x.getMinutes(), title: e.title || "Untitled",
                    end: whole || !e.end ? -1 : Math.min(1440, x.getHours() * 60 + x.getMinutes() + Math.round((e.end - e.start) / 60000)) });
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

// What "Extract" is offered for.
function archive(name) { return /\.(zip|7z|rar|tar|tgz|tbz2|txz|tar\.(gz|xz|zst|bz2|lz4|lzma))$/i.test(name); }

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

// Local paths out of dropped file:// addresses. Anything else is left out.
function paths(urls) {
    const out = [];
    for (const u of Array.from(urls || [])) {
        const m = String(u).match(/^file:\/\/[^\/]*(\/.*)$/);
        if (!m)
            continue;
        try { out.push(decodeURIComponent(m[1]).replace(/(.)\/+$/, "$1")); } catch (e) {}
    }
    return out;
}

function oneLine(text, most) {
    const t = String(text || "").replace(/\s+/g, " ").trim();
    return t.length > most ? t.slice(0, most - 1) + "…" : t;
}
// The readable words of a web page: no menus, scripts or footers. It goes
// through the page once, so a badly made one cannot freeze the shell.
function pageText(html) {
    const lower = html.toLowerCase();
    const parts = [];
    const spots = { main: [], article: [] };       // where these begin and end in "parts"
    const tags = /<!--|<(\/?)([a-z][a-z0-9-]*)[^>]*(?:>|$)/gi;
    let at = 0;
    let hidden = "";
    let deep = 0;
    let m;
    while ((m = tags.exec(html)) !== null) {
        if (hidden === "" && m.index > at)
            parts.push(html.slice(at, m.index));
        at = tags.lastIndex;
        if (m[0] === "<!--") {
            const end = html.indexOf("-->", at);
            tags.lastIndex = at = end < 0 ? html.length : end + 3;
            continue;
        }
        const name = m[2].toLowerCase();
        const closing = m[1] === "/";
        if (!closing && /^(script|style|noscript|template|title|iframe|textarea)$/.test(name)) {
            const end = lower.indexOf("</" + name, at);
            tags.lastIndex = at = end < 0 ? html.length : end;
            continue;
        }
        if (hidden !== "") {
            if (name === hidden)
                deep += closing ? -1 : 1;
            if (deep === 0)
                hidden = "";
            continue;
        }
        if (!closing && /^(nav|footer|aside|svg)$/.test(name)) {
            hidden = name;
            deep = 1;
        } else if (name === "li" && !closing) {
            parts.push("\n- ");
        } else if ((name === "td" || name === "th") && closing) {
            parts.push(" | ");
        } else if (/^(br|p|div|h[1-6]|tr|section|main|article|ul|ol|table|blockquote|pre|header)$/.test(name)) {
            if (spots[name])
                spots[name].push(parts.length);
            parts.push("\n");
        }
    }
    if (hidden === "" && at < html.length)
        parts.push(html.slice(at));
    // Most pages mark their main part. Use it when there is enough in it.
    let text = "";
    for (const name of ["main", "article"]) {
        const s = spots[name];
        if (text === "" && s.length > 1) {
            const inside = parts.slice(s[0], s[s.length - 1]).join("");
            text = inside.trim().length > 400 ? inside : "";
        }
    }
    text = text || parts.join("");
    const names = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " ", euro: "€", eacute: "é", egrave: "è", agrave: "à", ecirc: "ê", ccedil: "ç",
        rsquo: "’", lsquo: "‘", ldquo: "“", rdquo: "”", laquo: "«", raquo: "»", hellip: "…", mdash: "—", ndash: "–", deg: "°", copy: "©" };
    text = text.replace(/&(#x?[0-9a-f]{1,8}|\w{1,12});/gi, (all, code) => {
        if (code[0] !== "#")
            return names[code] ?? all;
        const n = /^#x/i.test(code) ? parseInt(code.slice(2), 16) : parseInt(code.slice(1));
        return n > 0 && n < 0x110000 ? String.fromCodePoint(n) : "";
    });
    return text.split("\n").map(l => l.replace(/\s+/g, " ").trim()).filter(l => l !== "" && l !== "-" && !/^[|\s]+$/.test(l)).join("\n");
}

// Where the assistant wants to write, or why it may not. scripts/write.sh checks
// the same again, and its sandbox makes sure.
// With "whole" the folder itself is fine too, to list what is in it.
function place(path, home, allowed, keptOut, whole) {
    const no = why => ({ error: why });
    if (typeof path !== "string" || path.trim() === "")
        return no("the path is missing");
    let p = path.trim().normalize("NFC");
    if (whole && p !== "/")
        p = p.replace(/\/$/, "");
    if (p.startsWith("~/"))
        p = home + p.slice(1);
    if (!p.startsWith("/"))
        return no("the path must be complete, such as ~/Documents/note.md");
    // Control and invisible characters could make a name look like another one.
    if (/[\u0000-\u001f\u007f-\u009f\u00ad\u061c\u180e\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff\ufffd\\]/.test(p) || p.length > 1000)
        return no("this name is not allowed");
    const parts = p.slice(1).split("/");
    if (parts.some(x => x === "" || x === "." || x === ".." || x !== x.trim() || x.length > 120))
        return no("this path is not allowed");
    const under = (x, folder) => (x + "/").startsWith(folder + "/");
    const root = allowed.filter(f => under(p, f) && (whole || p !== f)).sort((a, b) => b.length - a.length)[0];
    if (!root)
        return no("this folder is not one the user chose. Allowed: " + (allowed.join(", ") || "none yet"));
    const same = x => x.normalize("NFC").toLowerCase();
    if (keptOut.some(f => under(same(p), same(f))))
        return no("the user keeps you out of this folder");
    const rest = p.slice(root.length + 1);
    if (rest === "")
        return { root: root, rest: "", path: p };
    if (rest.split("/").some(x => x.startsWith(".")))
        return no("hidden files and folders are always closed");
    if (/\.desktop$/i.test(rest))
        return no("this kind of file is never written");
    return { root: root, rest: rest, path: p };
}
// Its size once saved, or 0 when it is not plain text of a sensible length.
function textSize(text) {
    if (typeof text !== "string" || text === "" || /[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f\u202a-\u202e\u2066-\u2069]/.test(text))
        return 0;
    let n = 0;
    try { n = unescape(encodeURIComponent(text)).length; } catch (e) {}
    return n <= 100000 ? n : 0;
}
function shortPath(path, home) { return (path + "/").startsWith(home + "/") ? "~" + path.slice(home.length) : path; }

// The helper speaks of the glass itself. When the picture is turned on it, "up"
// for you is another side of the glass. "transform" is Hyprland's 0 to 7.
function turned(gesture, transform) {
    const words = gesture.split(" ");
    const edges = words[0] === "edge";
    const ring = edges ? ["top", "right", "bottom", "left"] : ["up", "right", "down", "left"];
    const at = ring.indexOf(words[words.length - 1]);
    if (at < 0)
        return gesture;
    words[words.length - 1] = ring[(at + (transform % 4)) % 4];
    return words.join(" ");
}

// Public holidays, worked out here, so they need no connection.
function holidays(year, country) {
    // Easter Sunday, by the usual Gregorian rule.
    const a = year % 19, b = Math.floor(year / 100), c = year % 100;
    const h = (19 * a + b - Math.floor(b / 4) - Math.floor((b - Math.floor((b + 8) / 25) + 1) / 3) + 15) % 30;
    const l = (32 + 2 * (b % 4) + 2 * Math.floor(c / 4) - h - c % 4) % 7;
    const m = Math.floor((a + 11 * h + 22 * l) / 451);
    const n = h + l - 7 * m + 114;
    const month = Math.floor(n / 31), day = n % 31 + 1;
    const on = (mo, d, title) => ({ day: year * 10000 + mo * 100 + d, title: title });
    const easter = (by, title) => ({ day: key(new Date(year, month - 1, day + by)), title: title });
    const shared = [on(1, 1, "New Year's Day"), easter(1, "Easter Monday"), on(5, 1, "Labour Day"), easter(39, "Ascension Day"),
        easter(50, "Whit Monday"), on(12, 25, "Christmas Day")];
    const france = shared.concat([on(5, 8, "Victory Day"), on(7, 14, "Bastille Day"), on(8, 15, "Assumption Day"),
        on(11, 1, "All Saints' Day"), on(11, 11, "Armistice Day")]);
    const own = {
        "FR": france,
        "FR-ALSACE": france.concat([easter(-2, "Good Friday"), on(12, 26, "St Stephen's Day")]),
        "BE": shared.concat([on(7, 21, "Belgian National Day"), on(8, 15, "Assumption Day"), on(11, 1, "All Saints' Day"), on(11, 11, "Armistice Day")]),
        "LU": shared.concat([on(5, 9, "Europe Day"), on(6, 23, "National Day"), on(8, 15, "Assumption Day"), on(11, 1, "All Saints' Day"), on(12, 26, "St Stephen's Day")]),
        "DE": shared.concat([easter(-2, "Good Friday"), on(10, 3, "German Unity Day"), on(12, 26, "Second Christmas Day")])
    };
    return own[String(country).toUpperCase()] || [];
}

// Several computers each keep their own file. Together: for each item, the
// newest version wins, and a removed one stays removed.
function together(files) {
    const best = {};
    for (const name in files)
        for (const x of files[name]) {
            const old = best[x.id];
            if (!old || x.stamp > old.stamp || (x.stamp === old.stamp && x.gone && !old.gone))
                best[x.id] = x;
        }
    return best;
}
// Only what looks right gets in: the file comes from another computer.
function readShared(text) {
    const data = JSON.parse(text);
    if (!data || !Array.isArray(data.items))
        throw new Error("not a calendar file");
    return data.items.filter(x => x && typeof x.id === "string" && x.id.length < 80 && typeof x.stamp === "number"
        && (x.gone === true
            || (x.kind === "event" && Number.isInteger(x.day) && typeof x.title === "string")
            || (x.kind === "tag" && typeof x.name === "string" && x.name.length <= 100)
            || (x.kind === "memory" && typeof x.text === "string" && x.text.length <= 300)
            || (x.kind === "feed" && typeof x.name === "string" && /^(https?|webcal):\/\/\S+$/i.test(x.url))));
}

// Shortcuts, from what "hyprctl binds" prints and the text of your Lua files.
function keyName(key) {
    const names = { "return": "Enter", period: ".", comma: ",", slash: "/", minus: "-", equal: "=", grave: "`", space: "Space", escape: "Esc", left: "Left", right: "Right", up: "Up", down: "Down", tab: "Tab", backspace: "Backspace",
        "mouse:272": "Left click", "mouse:273": "Right click", "mouse:274": "Middle click", mouse_down: "Scroll down", mouse_up: "Scroll up", print: "Print Screen",
        xf86audioraisevolume: "Volume up", xf86audiolowervolume: "Volume down", xf86audiomute: "Mute", xf86audiomicmute: "Mute microphone",
        xf86monbrightnessup: "Brightness up", xf86monbrightnessdown: "Brightness down", xf86audioplay: "Play", xf86audionext: "Next", xf86audioprev: "Previous" };
    return names[key.toLowerCase()] || (key.length === 1 ? key.toUpperCase() : key.replace(/^xf86/i, ""));
}
function plainAction(code) {
    let m;
    if ((m = code.match(/exec_cmd\(\s*(["'])(.*?)\1/)))
        return "Run " + m[2];
    if ((m = code.match(/focus\(\s*\{\s*workspace\s*=\s*["']?([^"'}\s,]+)/)))
        return "Go to workspace " + m[1];
    if ((m = code.match(/window\.move\(\s*\{\s*workspace\s*=\s*["']?([^"'}\s,]+)/)))
        return "Move the window to workspace " + m[1];
    if ((m = code.match(/hl\.dsp\.([a-z_.]+)\(\s*(.*?)\)/)))
        return (m[1].replace(/[._]/g, " ") + " " + m[2].replace(/[{}"']/g, "").replace(/\w+\s*=\s*/g, "")).replace(/\s+/g, " ").trim().replace(/^./, c => c.toUpperCase());
    return "";
}
function every(text, pattern) {
    const out = [];
    let m;
    while ((m = pattern.exec(text)) !== null)
        out.push(m);
    return out;
}
function shortcuts(binds, files) {
    const mods = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]];
    const order = { SUPER: "Super", MOD4: "Super", WIN: "Super", LOGO: "Super", CTRL: "Ctrl", CONTROL: "Ctrl", ALT: "Alt", SHIFT: "Shift" };
    // What your files say, by keys. Simple names such as mainMod are filled in.
    const values = {};
    for (const m of every(files, /^\s*(?:local\s+)?(\w+)\s*=\s*(["'])([^"'\n]*)\2/gm))
        values[m[1]] = m[3];
    const known = {};
    for (const m of every(files, /^\s*hl\.bind\(\s*((?:["'][^"'\n]*["']|\w+)(?:\s*\.\.\s*(?:["'][^"'\n]*["']|\w+))*)\s*,\s*(.+)$/gm)) {
        const keys = m[1].split("..").map(p => p.trim()).map(p => /^["']/.test(p) ? p.slice(1, -1) : values[p] || "").join("");
        const parts = keys.split("+").map(p => p.trim()).filter(p => p !== "");
        const key = parts.filter(p => !order[p.toUpperCase()]).join(" ");
        const held = parts.map(p => order[p.toUpperCase()]).filter(p => p);
        known[mods.map(x => x[1]).filter(x => held.includes(x)).concat([keyName(key)]).join(" + ")] = plainAction(m[2]);
    }
    const out = [];
    const seen = {};
    for (const block of binds.split(/\n(?=bind)/)) {
        const f = {};
        for (const line of block.split("\n").slice(1)) {
            const m = line.match(/^\s*([a-z_ ]+):\s?(.*)$/i);
            if (m)
                f[m[1].trim().toLowerCase()] = m[2].trim();
        }
        const key = f.key || (Number(f.keycode) > 0 ? "Key " + f.keycode : "");
        if (key === "")
            continue;
        const mask = Number(f.modmask || 0);
        const keys = mods.filter(m => mask & m[0]).map(m => m[1]).concat([keyName(key)]).join(" + ");
        const lua = /^__lua$|^HL\./.test(f.dispatcher || "") || !f.dispatcher;
        const does = f.description || (lua ? known[keys] : f.dispatcher === "exec" ? "Run " + f.arg : (f.dispatcher + " " + (f.arg || "")).trim()) || "No description";
        const where = f.submap ? " (in " + f.submap + ")" : "";
        if (!seen[keys + does + where])
            out.push({ keys: keys, does: does + where });
        seen[keys + does + where] = true;
    }
    return out;
}

// What scripts/sync.sh found out, in plain words: { good, text }.
// What scripts/sync.sh found. known: the other computers in Syncthing, with
// "shares" when they are in the calendar folder and "on" when connected now.
function syncState(out, path) {
    const lines = out.trim().split("\n");
    const no = text => ({ good: false, ready: false, text: text, code: "", known: [], folder: null });
    if (lines[0] === "" || lines[0] === "missing")
        return no("Syncthing is not on this computer. Set halfmoon.sync.enable = true; in NixOS and rebuild, or use your own");
    if (lines[0] === "stopped")
        return no("Syncthing is installed but not running");
    if (lines[0] === "refused")
        return no("Syncthing runs, but its settings could not be found or it did not answer");
    if (lines[0].indexOf("other ") === 0)
        return no("Syncthing runs as the user " + lines[0].slice(6) + ", who cannot reach your files. Set services.syncthing.user to your own name");
    const read = i => { try { return JSON.parse(lines[i]); } catch (e) { return null; } };
    const list = x => Array.isArray(x) ? x : [];
    const me = (read(0) || {}).myID || "";
    const folder = list(read(2)).filter(f => f.id === "halfmoon-calendar")[0] || null;
    const links = (read(1) || {}).connections || {};
    const inside = folder ? list(folder.devices).map(d => d.deviceID) : [];
    const known = list(read(4)).filter(d => d.deviceID !== me).map(d => ({
        id: d.deviceID, name: d.name || d.deviceID.slice(0, 7), shares: inside.includes(d.deviceID), on: !!(links[d.deviceID] && links[d.deviceID].connected)
    }));
    const say = (good, text) => ({ good: good, ready: true, text: text, code: me, known: known, folder: folder });
    const others = known.filter(d => d.shares);
    const tidy = p => String(p || "").replace(/\/+$/, "");
    if (others.length === 0)
        return say(false, known.length > 0 ? "Choose the computer that shares your calendar. Do the same on that one" : "Syncthing runs here. Add the code of your other computer, and this one's code there");
    if (path && folder.path && folder.path[0] === "/" && tidy(folder.path) !== tidy(path))
        return say(false, "Syncthing keeps the calendar in " + folder.path + ", but this shell looks in " + path + ". Set sharedFolder in config.json to the first");
    if (folder.paused)
        return say(false, "Sharing is paused in Syncthing");
    const state = read(3) || {};
    if (state.error || state.state === "error")
        return say(false, "Syncthing has trouble with the folder: " + (state.error || "unknown"));
    if (!others.some(d => d.on))
        return say(false, others.map(d => d.name).join(" and ") + " cannot be reached right now. It must be on, and know this computer too. The first time takes a minute or two");
    return say(true, "Connected to " + others.filter(d => d.on).map(d => d.name).join(" and "));
}
// A code as people paste it: spaces and small letters are fine.
function syncCode(text) {
    const c = text.toUpperCase().replace(/[\s-]/g, "");
    return /^[A-Z2-7]{56}$/.test(c) ? c.match(/.{7}/g).join("-") : "";
}
// The JSON to give scripts/sync.sh so that exactly these computers share it.
function syncPlan(state, wanted, path) {
    const known = state.known.map(d => d.id);
    const old = state.folder || { id: "halfmoon-calendar", label: "Halfmoon calendar", path: path, type: "sendreceive", fsWatcherEnabled: true, fsWatcherDelayS: 2, devices: [] };
    const kept = (old.devices || []).filter(d => d.deviceID === state.code || wanted.some(w => w.id === d.deviceID));
    const added = [{ id: state.code }].concat(wanted).filter(w => !kept.some(d => d.deviceID === w.id)).map(w => ({ deviceID: w.id }));
    return [JSON.stringify(Object.assign({}, old, { devices: kept.concat(added) }))]
        .concat(wanted.filter(w => !known.includes(w.id)).map(w => JSON.stringify({ deviceID: w.id, name: w.name, addresses: ["dynamic"] })));
}

function printerName(name) { return name.replace(/_+/g, " ").trim(); }
// What scripts/print.sh lists.
function printers(out) {
    const lines = out.trim().split("\n");
    const found = {};
    const jobs = [];
    let usual = "";
    if (lines[0] !== "ok")
        return { on: false, list: [], jobs: [] };
    for (const line of lines.slice(1)) {
        const f = line.split("\t");
        if (f[0] === "P" && f[1])
            found[f[1]] = { name: f[1], nice: printerName(f[1]), added: f[2] === "permanent", address: /:\/\//.test(f[3] || "") ? f[3] : "", state: "ready", usual: false };
        else if (f[0] === "D")
            usual = f[1];
        else if (f[0] === "S") {
            // Older versions do not say which ones were added, but these were.
            if (!found[f[1]])
                found[f[1]] = { name: f[1], nice: printerName(f[1]), added: true, address: "", state: "ready", usual: false };
            found[f[1]].state = f[2];
        } else if (f[0] === "J")
            jobs.push({ id: f[1], who: f[2], size: Number(f[3]) || 0 });
    }
    const list = Object.values(found);
    for (const p of list)
        p.usual = p.name === usual;
    list.sort((a, b) => (b.usual - a.usual) || (b.added - a.added) || (a.nice < b.nice ? -1 : 1));
    return { on: true, list: list, jobs: jobs };
}

// --- Cloud models. They all speak the same language, with small differences.

// The chat as Ollama wants it, turned into what a cloud service wants.
function cloudMessages(list, service) {
    const kinds = { "/9j": "jpeg", "iVB": "png", "R0l": "gif", "Ukl": "webp" };
    const out = [];
    let open = [];         // calls that have no result yet
    let number = 0;
    // A service refuses the whole chat when one result is missing.
    const close = () => {
        for (const id of open)
            out.push({ role: "tool", tool_call_id: id, content: "No result" });
        open = [];
    };
    for (const t of list) {
        if (t.role === "tool") {
            if (open.length > 0)
                out.push({ role: "tool", tool_call_id: open.shift(), content: t.content });
            continue;
        }
        close();
        if (t.role === "assistant" && (t.tool_calls || []).length > 0) {
            const calls = t.tool_calls.map((c, i) => {
                // Nine letters and digits: the strictest of them wants exactly that.
                const id = "hm" + String(1000000 + number++);
                open.push(id);
                const call = { id: id, type: "function", function: { name: c.function.name, arguments: JSON.stringify(c.function.arguments || {}) } };
                // Gemini wants its own note back, or this word when there is none.
                if (service === "google")
                    call.extra_content = c.extra_content || (i === 0 ? { google: { thought_signature: "skip_thought_signature_validator" } } : undefined);
                return call;
            });
            out.push({ role: "assistant", content: t.content || null, tool_calls: calls });
        } else if ((t.images || []).length > 0) {
            out.push({ role: t.role, content: [{ type: "text", text: t.content }].concat(t.images.map(b => ({
                type: "image_url", image_url: { url: "data:image/" + (kinds[b.slice(0, 3)] || "png") + ";base64," + b }
            }))) });
        } else if (t.content) {
            out.push({ role: t.role, content: t.content });
        }
    }
    close();
    return out;
}
// Only what was said to this service. The rest of the chat stays here.
function onlyFrom(turns, place) {
    let start = turns.length;
    while (start > 0 && (turns[start - 1].place || "") === place)
        start--;
    return turns.slice(start);
}
function cloudStart() { return { answer: "", calls: [], trouble: "", thinking: false, read: 0, wrote: 0 }; }
// One line of the answer, added to what came before.
function cloudLine(got, line) {
    if (line.slice(0, 5) !== "data:")
        return;
    let part;
    try { part = JSON.parse(line.slice(5)); } catch (e) { return; }
    if (part.error)
        got.trouble = part.error.message || String(part.error);
    if (part.usage) {
        got.read = part.usage.prompt_tokens || got.read;
        got.wrote = part.usage.completion_tokens || got.wrote;
    }
    const delta = ((part.choices || [])[0] || {}).delta;
    if (!delta)
        return;
    if (typeof delta.content === "string")
        got.answer += delta.content;
    else
        for (const piece of delta.content || []) {
            if (piece.type === "text")
                got.answer += piece.text || "";
            else
                got.thinking = true;
        }
    if (delta.reasoning || delta.reasoning_content)
        got.thinking = true;
    for (const c of delta.tool_calls || []) {
        const at = c.index === undefined || c.index === null ? -1 : c.index;
        const last = got.calls[got.calls.length - 1];
        let call = at < 0 ? last : got.calls.filter(x => x.at === at).pop();
        // Some give every call the same number, and only a new id tells them apart.
        if (!call || (c.id && call.id && c.id !== call.id)) {
            call = { at: at, id: "", name: "", text: "", extra: null };
            got.calls.push(call);
        }
        call.id = c.id || call.id;
        call.name = (c.function || {}).name || call.name;
        call.text += (c.function || {}).arguments || "";
        call.extra = c.extra_content || call.extra;
    }
}
// The calls the way the rest of the assistant knows them. Cut-off ones lose
// everything, so that half a file is never written.
function cloudCalls(got) {
    return got.calls.filter(c => c.name !== "").map(c => {
        let args = {};
        try { args = JSON.parse(c.text || "{}") || {}; } catch (e) {}
        const call = { function: { name: c.name, arguments: typeof args === "object" && !Array.isArray(args) ? args : {} } };
        if (c.extra)
            call.extra_content = c.extra;
        return call;
    });
}
function cloudTrouble(status, text, name, key) {
    let said = "";
    try {
        let o = JSON.parse(text);
        if (Array.isArray(o))
            o = o[0];
        const e = o.error || o;
        said = typeof e === "string" ? e : e.message || o.message || o.detail || "";
        if (typeof said !== "string")
            said = JSON.stringify(said);
    } catch (e) {}
    if (key)
        said = said.split(key).join("[key]");
    said = said.replace(/\s+/g, " ").slice(0, 300);
    const what = status === 0 ? name + " cannot be reached. Check your connection."
        : status === 401 || status === 403 ? name + " did not accept your key."
        : status === 402 ? "Your account at " + name + " has no credit left."
        : status === 429 ? name + " says you reached a limit, or have no credit left."
        : status === 404 ? name + " does not know this model any more. Pick another one."
        : status >= 500 ? name + " has a problem right now. Try again later."
        : name + " did not accept this (" + status + ").";
    return what + (said !== "" ? "\n\nIt says: " + said : "");
}
// What a service offers, without what cannot chat. can is empty when it does not say.
function cloudModels(text, service) {
    let list;
    try {
        const o = JSON.parse(text);
        list = Array.isArray(o) ? o : o.data || o.models || [];
    } catch (e) {
        return null;
    }
    const seen = {};
    const out = [];
    for (const m of list) {
        const id = String(m.id || m.name || "").replace(/^models\//, "");
        if (id === "" || seen[id] || (m.capabilities && m.capabilities.completion_chat === false)
            || /embed|whisper|tts|dall-e|moderation|transcri|realtime|(^|[-\/])(audio|image|sora|veo|imagen|lyria|aqa|ocr|babbage|davinci)([-.\/]|$)/i.test(id))
            continue;
        seen[id] = true;
        let can = null;
        if (m.supported_parameters)
            can = ["completion"].concat(m.supported_parameters.includes("tools") ? ["tools"] : [], ((m.architecture || {}).input_modalities || []).includes("image") ? ["vision"] : []);
        else if (service === "mistral" && m.capabilities)
            can = ["completion"].concat(m.capabilities.function_calling ? ["tools"] : [], m.capabilities.vision ? ["vision"] : []);
        out.push({ name: id, can: can });
    }
    return out.sort((a, b) => a.name < b.name ? -1 : 1);
}
// Where a key may be sent: never in the open, except to this computer or your home.
function cloudAddress(text) {
    const url = text.trim().replace(/\/+$/, "").replace(/\/chat\/completions$/, "");
    if (/^https:\/\/[^\s\/@]+(\/[^\s@?#]*)?$/i.test(url))
        return url;
    return /^http:\/\/(localhost|127\.0\.0\.1|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+)(:\d+)?(\/[^\s@?#]*)?$/i.test(url) ? url : "";
}

// Things that never belong in the assistant's memory: card and bank numbers,
// keys, and passwords. It cannot catch everything, but it catches the usual.
function tooSecret(text) {
    const digits = text.replace(/[\s.-]/g, "");
    return /\d{13,}/.test(digits) || /\b[A-Z]{2}\d{2}[A-Z0-9]{10,}\b/i.test(digits)
        || /\b(pass ?word|mot de passe|passphrase|pin( code)?|code pin|api key|secret key)\b.{0,12}(:|=|\bis\b|\best\b)/i.test(text)
        || /\b(sk|ghp|glpat|xox[bp])[-_][A-Za-z0-9_-]{8,}/.test(text);
}

// The steps of a routine, however a model writes them down.
function routineSteps(raw) {
    let list = raw;
    if (typeof list === "string")
        try { list = JSON.parse(list); } catch (e) { return []; }
    if (list && !Array.isArray(list) && typeof list === "object")
        list = list.steps || [list];
    return (Array.isArray(list) ? list : []).map(s => {
        if (!s || typeof s !== "object")
            return { skill: "", args: {} };
        let skill = s.skill || s.name || s.tool || s.action || "";
        let args = s.args || s.arguments || s.parameters || s.with;
        if (typeof args === "string")
            try { args = JSON.parse(args); } catch (e) { args = null; }
        if (!skill && Object.keys(s).length === 1) {
            skill = Object.keys(s)[0];
            args = s[skill];
        }
        // Everything beside the skill, when it was written flat.
        if (!args || typeof args !== "object") {
            args = Object.assign({}, s);
            for (const k of ["skill", "tool", "action", "args", "arguments", "parameters", "with"])
                if (args[k] === skill || typeof args[k] === "object")
                    delete args[k];
        }
        return { skill: String(skill), args: args };
    });
}
function plainName(text) {
    return String(text || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\b(mode|routine|my|the|mon|ma|le|la)\b/g, " ").replace(/[^a-z0-9]+/g, " ").trim();
}

// What scripts/nixos.sh found, in words for the model.
function nixAnswer(text, search) {
    let d;
    try { d = JSON.parse(text); } catch (e) { return "Error: the search did not work"; }
    const out = [];
    const clip = (t, n) => { const x = String(t || "").replace(/\s+/g, " ").trim(); return x.length > n ? x.slice(0, n) + "..." : x; };
    for (const o of d.options || []) {
        const value = o.type === "boolean" ? "true" : o.example ? clip(o.example, 120) : "...";
        out.push("Option " + o.name + " (" + clip(o.type, 60) + (o["default"] ? ", default " + clip(o["default"], 60) : "") + "): " + clip(o.about, 160) + "\n  Line: " + o.name + " = " + value + ";");
    }
    for (const p of d.packages || [])
        out.push("Package " + p.name + " " + p.version + ": " + clip(p.about, 120) + "\n  Line: environment.systemPackages = [ pkgs." + p.name + " ];");
    const missing = (d.missing || []).map(m => m === "options" ? "The list of options is not on this computer yet: rebuild with the current halfmoon.nix." : "The packages could not be searched.");
    if (out.length === 0)
        return (missing.length > 0 ? "Error: " + missing.join(" ") : "Nothing found for \"" + search + "\". Try one simpler English word.");
    return "From this computer's own NixOS version:\n" + out.join("\n") + (missing.length > 0 ? "\n" + missing.join(" ") : "")
        + "\nGive the user the exact line that fits, and prefer an option such as programs.NAME.enable over a bare package. You cannot change their configuration: they add the line themselves and rebuild.";
}

// ---- Screens ----
// { name, x, y, w, h } in the sizes your windows see.

function overlap(a, b) { return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h; }
function touching(a, b) {
    const across = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
    const down = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
    return (across === 0 && down > 0) || (down === 0 && across > 0);
}
// The nearest spot for one screen where it touches another and covers none.
function dock(one, others) {
    if (others.length === 0)
        return { x: 0, y: 0 };
    const spots = [];
    // Edges and middles that nearly meet, do meet.
    const along = (at, size, from, length) => {
        const near = Math.max(from - size + Math.min(size, length) / 4, Math.min(from + length - Math.min(size, length) / 4, at));
        for (const mark of [from, from + length - size, from + (length - size) / 2])
            if (Math.abs(near - mark) < Math.max(size, length) * 0.12)
                return Math.round(mark);
        return Math.round(near);
    };
    for (const o of others) {
        const y = along(one.y, one.h, o.y, o.h);
        const x = along(one.x, one.w, o.x, o.w);
        spots.push({ x: o.x + o.w, y: y }, { x: o.x - one.w, y: y }, { x: x, y: o.y + o.h }, { x: x, y: o.y - one.h });
    }
    const far = s => Math.pow(s.x - one.x, 2) + Math.pow(s.y - one.y, 2);
    const free = spots.filter(s => !others.some(o => overlap(Object.assign({}, one, s), o))).sort((a, b) => far(a) - far(b));
    // Always free: to the right of everything.
    return free[0] || { x: Math.max.apply(null, others.map(o => o.x + o.w)), y: others[0].y };
}
// All of them side by side again, starting at 0, 0. The one you moved goes last,
// so it finds its place around the others.
function arrange(list, moved) {
    const order = list.slice().sort((a, b) => (a.name === moved) - (b.name === moved) || a.x - b.x || a.y - b.y);
    let done = [];
    // Nothing to do when they all hang together already.
    const joined = order.slice(0, 1);
    for (let i = 0; i < joined.length; i++)
        joined.push.apply(joined, order.filter(s => !joined.includes(s) && touching(s, joined[i])));
    if (joined.length === order.length && !order.some((a, i) => order.some((b, j) => j < i && overlap(a, b))))
        done = order.slice();
    for (const s of done.length > 0 ? [] : order) {
        const good = done.length === 0 || (done.some(o => touching(s, o)) && !done.some(o => overlap(s, o)));
        done.push(good ? Object.assign({}, s) : Object.assign({}, s, dock(s, done)));
    }
    const left = Math.min.apply(null, done.map(s => s.x)), top = Math.min.apply(null, done.map(s => s.y));
    return list.map(s => {
        const d = done.find(x => x.name === s.name);
        return Object.assign({}, s, { x: d.x - left, y: d.y - top });
    });
}
// Sizes where every window lands on whole pixels, as Hyprland wants them.
function scales(width, height) {
    const out = [];
    for (let n = 120; n <= 360; n++)
        if (width * 120 % n === 0 && height * 120 % n === 0 && width * 120 / n >= 900 && height * 120 / n >= 500)
            out.push(n / 120);
    return out;
}
// "2560x1440@143.97Hz" ... -> [{ w, h, rates: [143.97, 60] }], the largest first.
function modes(list) {
    const out = [];
    for (const text of list || []) {
        const m = String(text).match(/^(\d+)x(\d+)@([\d.]+)/);
        if (!m)
            continue;
        let one = out.find(o => o.w === Number(m[1]) && o.h === Number(m[2]));
        if (!one)
            out.push(one = { w: Number(m[1]), h: Number(m[2]), rates: [] });
        if (!one.rates.includes(Number(m[3])))
            one.rates.push(Number(m[3]));
    }
    for (const o of out)
        o.rates.sort((a, b) => b - a);
    return out.sort((a, b) => b.w * b.h - a.w * a.h);
}
// One screen as a Hyprland rule, in the new and the old way of writing.
function screenRule(s) {
    if (!/^[\w-]+$/.test(s.name))
        return null;
    if (s.off)
        return { lua: 'hl.monitor({ output = "' + s.name + '", disabled = true })', classic: "keyword monitor " + s.name + ",disable" };
    const mode = s.pw + "x" + s.ph + "@" + Number(s.rate).toFixed(2);
    const scale = Number(Number(s.scale).toFixed(6));
    return {
        lua: 'hl.monitor({ output = "' + s.name + '", disabled = false, mode = "' + mode + '", position = "' + s.x + "x" + s.y + '", scale = ' + scale + ", transform = " + s.turn + " })",
        classic: "keyword monitor " + s.name + "," + mode + "," + s.x + "x" + s.y + "," + scale + ",transform," + s.turn
    };
}

// ---- Versions ----
// "firefox: 142.0 -> 143.0, +1.2 MiB" lines of nix store diff-closures.
function changes(text) {
    const out = [];
    for (const line of String(text || "").split("\n")) {
        const m = line.trim().match(/^([^:]+): (.*)$/);
        if (!m)
            continue;
        const size = m[2].match(/([+-][\d.]+ [KMG]iB)$/);
        const what = m[2].replace(/,? ?[+-][\d.]+ [KMG]iB$/, "");
        const v = what.split(" → ");
        const none = x => x === "∅" || x === undefined;
        // Without a version it only got rebuilt, which says nothing to you.
        if (v.length < 2 || (v[0] === "ε" && v[1] === "ε"))
            continue;
        const show = x => x.split(", ").filter(y => y !== "ε").slice(0, 2).join(", ");
        out.push({ name: m[1], kind: none(v[0]) ? "new" : none(v[1]) ? "gone" : "changed", from: none(v[0]) ? "" : show(v[0]), to: none(v[1]) ? "" : show(v[1]), size: size ? size[1] : "" });
    }
    const order = { changed: 0, "new": 1, gone: 2 };
    return out.sort((a, b) => order[a.kind] - order[b.kind] || a.name.localeCompare(b.name));
}

// ---- Which skills a question needs ----
// On a computer without a fast graphics card, reading the list of skills is most
// of the wait. So only those your words hint at are offered there.
const HINTS = {
    read_page: /https?:|www\.|\w\.(com|org|net|fr|io)\b|\bpage|website|\bsite\b|\blink\b|\blien/,
    set_switch: /\bturn|switch|enable|disable|wi-?fi|bluetooth|silent|silence|\bmute|disturb|night|\bdark|awake|\bcoupe|allume|eteins|activ|nuit/,
    set_level: /volume|bright|\bloud|quiet|\bdim\b|\bsound|\bson\b|luminosite|plus fort|moins fort|percent|%/,
    play_sound_on: /headphone|headset|speaker|earbud|\boutput|\bsound|casque|ecouteur|enceinte|haut-?parleur|\bson\b/,
    control_music: /music|\bsong|\btrack|\bpause|\bplay|\bnext\b|previous|\bskip|spotify|musique|chanson|\bmorceau|suivant/,
    open_app: /\bopen|launch|\bstart|\brun\b|\bshow|bring up|ouvr|\blance|demarre|affiche|montre/,
    list_windows: /\bclose|\bquit|\bkill|window|\bopen\b|ferme|quitte|fenetre|ouvert/,
    close_app: /\bclose|\bquit|\bkill|\bexit|ferme|quitte/,
    show_workspace: /workspace|\bdesktop|\bbureau|\bespace/,
    read_calendar: /calend|agenda|\bevent|appointment|meeting|\bplan|schedule|today|tonight|tomorrow|\bweek|month|birthday|holiday|\bfree\b|busy|(mon|tues|wednes|thurs|fri|satur|sun)day|rendez|\brdv|aujourd|demain|semaine|\bmois|anniversaire|vacances|reunion|evenement|\blibre|(lun|mar|mercre|jeu|vendre|same)di\b|dimanche/,
    add_event: /calend|agenda|\bevent|appointment|meeting|\bplan|schedule|\badd\b|birthday|(mon|tues|wednes|thurs|fri|satur|sun)day|tomorrow|rendez|\brdv|ajoute|demain|anniversaire|reunion|evenement|(lun|mar|mercre|jeu|vendre|same)di\b|dimanche/,
    set_timer: /timer|remind|alarm|minute|\bhour|\bwake me|minuteur|minuterie|rappel|\bheure|reveil/,
    focus_timer: /focus|pomodoro|concentr/,
    stop_timer: /timer|remind|alarm|minuteur|minuterie|rappel|reveil/,
    remember: /remember|forget|\bmemor|about me\b|note that|keep in mind|retiens|souviens|souvenir|oublie|n'oublie|rappelle-toi/,
    routine: /routine/,
    find_in_nixos: /\bnix|install|package|\boption|paquet/,
    computer_status: /computer|\bpc\b|laptop|processor|\bcpu|\bgpu|graphics|\bmemory|\bram\b|temperature|\bhot\b|\bheat|battery|\bstatus|\bslow|ordinateur|processeur|memoire|\bchaud|batterie|\blent/,
    power: /shut|restart|reboot|\bsleep|suspend|\block|log ?out|power off|\beteins|eteindre|redemarr|verrouill|\bveille/,
    list_files: /\bfind\b|\bcv\b|\btrouve|\bfile|folder|document|\bpdf|fichier|dossier|~\//,
    read_file: /\bcv\b|\bfile|folder|document|\bpdf|\bread|summar|fichier|dossier|\blis\b|\blire|resum|~\/|\.(txt|md|pdf|csv|nix)\b/,
    write_file: /\bwrite|\bsave|\bfile|\bcreate|ecri|enregistre|sauve|fichier|\bcree|~\/|\.(txt|md|csv|nix)\b/
};
// The skills hinted at in what you said, in the order they came up: adding to the
// end keeps what the model has read so far. "routines" are the saved names.
function hinted(turns, routines) {
    const out = ["web_search"];
    const words = x => " " + x.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").split(/[^a-z0-9]+/).join(" ").trim() + " ";
    const add = name => { if (!out.includes(name)) out.push(name); };
    for (const t of turns) {
        if (t.role === "user" && t.at) {
            const text = String(t.content || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\u2019/g, "'");
            for (const name of Object.keys(HINTS))
                if (HINTS[name].test(text))
                    add(name);
            if ((routines || []).some(r => words(r).trim() !== "" && words(text).includes(words(r))))
                add("routine");
        }
        // Whoever searches wants to read, too.
        for (const c of t.tool_calls || []) {
            const used = c.function ? c.function.name : "";
            if (used === "web_search")
                add("read_page");
            else if (HINTS[used])
                add(used);
        }
    }
    return out;
}

// The same list, sorted for reading: [{ name, rows: [{ keys: [], does, twice }] }].
// A row of numbers becomes one line, and what has no name comes last.
function shortcutGroups(list, typed) {
    const own = ["launcher", "assistant", "quick question", "control centre", "command center", "clipboard", "files", "wallpaper", "lock the screen", "all windows", "this list of shortcuts", "emoji"];
    const names = ["Halfmoon", "Apps and more", "Windows", "Workspaces", "Sound, light and media", "Without a description"];
    const place = k => {
        const d = k.does.toLowerCase();
        if (/volume|mute|brightness|^play$|^next$|^previous$|audio|media/i.test(k.keys.split(" + ").pop())) return 4;
        if (d === "no description") return 5;
        if (own.includes(d) || /halfmoon/.test(d)) return 0;
        if (/workspace/.test(d)) return 3;
        if (/^run |^open |^start /.test(d)) return 1;
        if (/window|float|full ?screen|split|focus|resize|swap|kill|close|group|pseudo|\bmove|layout/.test(d)) return 2;
        return 1;
    };
    const uses = {};
    for (const k of list)
        uses[k.keys] = (uses[k.keys] || 0) + 1;
    const groups = names.map(n => ({ name: n, rows: [] }));
    const series = {};
    for (const k of list) {
        const at = place(k);
        const parts = k.keys.split(" + ");
        const key = parts[parts.length - 1];
        const row = { keys: parts, does: k.does.replace(/^Window close$/i, "Close the window").replace(/^Run qs (?:-c halfmoon )?ipc (?:-c halfmoon )?call (?:shell )?/, "Halfmoon: "), twice: uses[k.keys] > 1 };
        // These keys say themselves what they do.
        if (at === 4 && k.does === "No description") {
            row.does = key;
            row.keys = parts.slice(0, -1).concat(["Media key"]);
        }
        const n = k.does.match(/^(.*\D)(\d+)$/);
        if (/^\d$/.test(key) && !row.twice && (at === 5 || n)) {
            const id = at + parts.slice(0, -1).join() + (n ? n[1] : "");
            const s = series[id] = series[id] || { group: at, mods: parts.slice(0, -1), text: n ? n[1] : "", rows: [], numbers: [], spot: groups[at].rows.length };
            if (s.rows.length === 0)
                groups[at].rows.push({ series: s });
            s.rows.push(row);
            s.numbers.push([Number(key) || 10, n ? n[2] : ""]);
            continue;
        }
        groups[at].rows.push(row);
    }
    const words = String(typed || "").toLowerCase().split(/[\s+]+/).filter(w => w !== "");
    const fits = r => {
        const text = (r.keys.join(" ") + " " + r.does).toLowerCase();
        return words.every(w => text.includes(w));
    };
    for (const g of groups) {
        const rows = [];
        for (const r of g.rows) {
            if (!r.series) {
                rows.push(r);
            } else if (r.series.rows.length < 3) {
                r.series.rows.forEach(x => rows.push(x));
            } else {
                const s = r.series;
                s.numbers.sort((a, b) => a[0] - b[0]);
                const first = s.numbers[0], last = s.numbers[s.numbers.length - 1];
                rows.push({ keys: s.mods.concat([first[0] % 10 + " to " + last[0] % 10]), does: s.text ? s.text + first[1] + " to " + last[1] : "No description", twice: false });
            }
        }
        g.rows = rows.filter(fits);
    }
    return groups.filter(g => g.rows.length > 0);
}

// ---- Calendar: countries and quick typing

// Those halfmoon works out by itself. The others come from Nager.Date, see Holidays.qml.
const homelands = { "FR": "France", "FR-ALSACE": "Alsace", "BE": "Belgium", "LU": "Luxembourg", "DE": "Germany" };
// Enough to search in while the full list has not been read yet.
const lands = { AR: "Argentina", AU: "Australia", AT: "Austria", BR: "Brazil", BG: "Bulgaria", CA: "Canada", CL: "Chile", CN: "China", CO: "Colombia", HR: "Croatia", CY: "Cyprus", CZ: "Czechia", DK: "Denmark", EE: "Estonia", FI: "Finland", GR: "Greece", HU: "Hungary", IS: "Iceland", ID: "Indonesia", IE: "Ireland", IT: "Italy", JP: "Japan", LV: "Latvia", LI: "Liechtenstein", LT: "Lithuania", MT: "Malta", MX: "Mexico", MA: "Morocco", MC: "Monaco", NL: "Netherlands", NZ: "New Zealand", NO: "Norway", PE: "Peru", PL: "Poland", PT: "Portugal", RO: "Romania", RS: "Serbia", SG: "Singapore", SK: "Slovakia", SI: "Slovenia", ZA: "South Africa", KR: "South Korea", ES: "Spain", SE: "Sweden", CH: "Switzerland", TN: "Tunisia", TR: "Türkiye", UA: "Ukraine", GB: "United Kingdom", US: "United States", VN: "Vietnam" };

// "FR", "FR, ES" or a list, as clean codes without doubles.
function countries(value) {
    const all = (typeof value === "string" ? value.split(",") : Array.from(value || [])).map(c => String(c).trim().toUpperCase());
    return all.filter((c, i) => (homelands[c] || /^[A-Z]{2}$/.test(c)) && all.indexOf(c) === i).slice(0, 20);
}
function landNames(text) {
    let raw;
    try { raw = JSON.parse(text); } catch (e) { return {}; }
    const out = {};
    for (const c of Array.isArray(raw) ? raw : [])
        if (c && /^[A-Z]{2}$/.test(c.countryCode) && typeof c.name === "string" && c.name !== "")
            out[c.countryCode] = c.name.slice(0, 60);
    return out;
}
// Days off in the whole country. Those of one region only are left out.
function landHolidays(text, year) {
    let raw;
    try { raw = JSON.parse(text); } catch (e) { return null; }
    if (!Array.isArray(raw))
        return null;
    const out = [];
    for (const h of raw) {
        const m = String(h && h.date).match(/^(\d{4})-(\d{2})-(\d{2})/);
        const kinds = [].concat((h && h.holidayTypes) || []);
        if (!m || Number(m[1]) !== year || h.nationalHoliday === false || (kinds.length > 0 && !kinds.includes("Public")))
            continue;
        out.push({ day: Number(m[1] + m[2] + m[3]), title: String(h.name || "Holiday").replace(/\s+/g, " ").trim().slice(0, 100) });
    }
    return out;
}
// The same day off in several countries is one line: { day, title, where: [] }
function mergedHolidays(all) {
    const by = {};
    const out = [];
    for (const h of all) {
        const id = h.day + h.title.toLowerCase();
        if (by[id]) {
            if (!by[id].where.includes(h.where))
                by[id].where.push(h.where);
        } else {
            by[id] = { day: h.day, title: h.title, where: [h.where] };
            out.push(by[id]);
        }
    }
    return out;
}
// Your tags: the first one is always there, whatever you call it.
function tags(items) {
    const base = items.find(t => t.id === "tag-mine");
    const clean = (t, id) => ({ id: id, name: String(t.name || "").trim().slice(0, 24) || "Tag", colour: Math.max(0, Math.min(7, Math.round(Number(t.colour) || 0))) });
    return [base ? clean(base, "mine") : { id: "mine", name: "Mine", colour: 0 }]
        .concat(items.filter(t => t.id !== "tag-mine").sort((a, b) => (a.made || 0) - (b.made || 0) || (a.id < b.id ? -1 : 1)).map(t => clean(t, t.id)));
}
function searched(names, typed, without) {
    const flat = x => x.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
    const want = flat(String(typed || "").trim());
    return Object.keys(names).filter(c => !without.includes(c) && (flat(names[c]).includes(want) || c.toLowerCase() === want))
        .sort((a, b) => (flat(names[b]).startsWith(want) ? 1 : 0) - (flat(names[a]).startsWith(want) ? 1 : 0) || names[a].localeCompare(names[b]));
}

// ---- Workspaces of each screen
// What Hyprland's own rules tie to a screen: number -> name.
function spaceRules(text, screens) {
    let raw;
    try { raw = JSON.parse(text); } catch (e) { return {}; }
    const out = {};
    for (const r of Array.isArray(raw) ? raw : []) {
        const id = String(r && r.workspaceString);
        const on = String((r && r.monitor) || "");
        const s = screens.find(x => on === x.name || (on.startsWith("desc:") && x.about !== "" && x.about.startsWith(on.slice(5).trim())));
        if (/^[1-9]\d{0,3}$/.test(id) && s && on !== "desc:")
            out[id] = s.name;
    }
    return out;
}
// names: the screens, main one first. live: { number: screen } for those that
// exist. Where a workspace really is comes first, then the rules. Free numbers
// fill up the rest, so each screen has at least "count".
function spaces(names, count, rules, live) {
    const where = {};
    for (const id in rules)
        if (names.includes(rules[id]))
            where[id] = rules[id];
    for (const id in live)
        if (names.includes(live[id]))
            where[id] = live[id];
        else
            delete where[id];
    const out = {};
    names.forEach(n => out[n] = Object.keys(where).filter(id => where[id] === n).map(Number));
    const block = id => names[Math.floor((id - 1) / count)];
    const taken = id => where[id] !== undefined || live[id] !== undefined;
    // 1 2 3 and 4 5 6, as long as nothing sits in another one's row.
    const rows = Object.keys(where).every(id => block(Number(id)) === undefined || block(Number(id)) === where[id]);
    if (rows)
        names.forEach((n, i) => {
            for (let id = i * count + 1; id <= (i + 1) * count && out[n].length < count; id++)
                if (!taken(id)) {
                    where[id] = n;
                    out[n].push(id);
                }
        });
    // Otherwise they take turns, the way Hyprland hands them out.
    let id = 1;
    while (names.some(n => out[n].length < count)) {
        const least = Math.min(...names.map(n => out[n].length));
        const n = names.find(x => out[x].length === least);
        while (taken(id))
            id++;
        where[id] = n;
        out[n].push(id);
    }
    names.forEach(n => out[n].sort((a, b) => a - b));
    return out;
}

// The size of a new kitty window, from scripts/kitty.sh. "cells" stands in when
// its settings do not give one in letters and lines, such as "78c".
function kittySize(text, cells) {
    const got = {};
    for (const line of String(text).split("\n")) {
        const at = line.indexOf(" ");
        if (at > 0)
            got[line.slice(0, at)] = line.slice(at + 1).trim();
    }
    const family = (got.font_family || "").replace(/^family=/, "").replace(/^(["'])(.*?)\1.*$/, "$2").trim();
    const size = ["initial_window_width", "initial_window_height"].map(k => got[k] || "");
    const own = size.every(v => /^\d+(px)?$/.test(v));
    return { font: family === "" || family === "auto" ? "monospace" : family, points: parseFloat(got.font_size) > 0 ? parseFloat(got.font_size) : 11,
        edge: (parseFloat(got.window_padding_width) || 0) + (parseFloat(got.window_margin_width) || 0),
        cells: size.map((v, i) => /^\d+c$/.test(v) ? parseInt(v) : cells[i]), pixels: own ? size.map(v => parseInt(v)) : [0, 0] };
}
// The size of a floating window that just opened, from "hyprctl -j clients".
function openedSize(text, address) {
    let all = [];
    try { all = JSON.parse(text); } catch (e) {}
    const w = all.find(w => String(w.address).replace(/^0x/, "") === address.replace(/^0x/, ""));
    return w && w.floating && !w.fullscreen && Array.isArray(w.size) && w.size[0] >= 300 && w.size[1] >= 200 ? [Math.round(w.size[0]), Math.round(w.size[1])] : null;
}
// Files a selection box touches. The cells fill rows of "across"; "gap" is how
// much of a cell's edge does not count.
function swept(count, across, wide, high, gap, a, b) {
    const x1 = Math.min(a.x, b.x), x2 = Math.max(a.x, b.x), y1 = Math.min(a.y, b.y), y2 = Math.max(a.y, b.y);
    const out = [];
    const last = Math.min(Math.ceil(count / across) - 1, Math.floor((y2 - gap) / high));
    for (let r = Math.max(0, Math.floor((y1 + gap) / high)); r <= last; r++)
        for (let c = 0; c < across; c++) {
            const i = r * across + c;
            if (i < count && x2 > c * wide + gap && x1 < (c + 1) * wide - gap && y2 > r * high + gap && y1 < (r + 1) * high - gap)
                out.push(i);
        }
    return out;
}

// ---- Your own events: { day, minutes, end, rep, skip }. Days are written as
// 20261226. rep is { every: day, week, month or year, n, days: [0 to 6], until }.
const weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"];
function dayNumber(k) { return Math.round(Date.UTC(Math.floor(k / 10000), Math.floor(k / 100) % 100 - 1, k % 100) / 864e5); }
function dayKey(n) { const d = new Date(n * 864e5); return d.getUTCFullYear() * 10000 + (d.getUTCMonth() + 1) * 100 + d.getUTCDate(); }
function weekday(k) { return (dayNumber(k) + 3) % 7; }
function dateOf(k) { return new Date(Math.floor(k / 10000), Math.floor(k / 100) % 100 - 1, k % 100); }
function clean(rep, day) {
    if (!rep || !["day", "week", "month", "year"].includes(rep.every))
        return null;
    const days = Array.from(rep.days || []).map(Number).filter((d, i, l) => d >= 0 && d < 7 && l.indexOf(d) === i).sort();
    return { every: rep.every, n: Math.max(1, Math.min(99, Math.round(Number(rep.n) || 1))), days: rep.every !== "week" ? [] : days.length > 0 ? days : [weekday(day)],
        until: Number(rep.until) > 0 ? Math.max(day, Number(rep.until)) : 0 };
}
function falls(e, k) {
    if (k < e.day || (e.skip || []).includes(k))
        return false;
    const p = e.rep;
    if (!p)
        return k === e.day;
    if (p.until && k > p.until)
        return false;
    const a = dayNumber(e.day), b = dayNumber(k);
    if (p.every === "day")
        return (b - a) % p.n === 0;
    if (p.every === "week")
        return p.days.includes((b + 3) % 7) && ((b - (b + 3) % 7) - (a - (a + 3) % 7)) / 7 % p.n === 0;
    if (k % 100 !== e.day % 100)
        return false;
    const months = (Math.floor(k / 10000) - Math.floor(e.day / 10000)) * 12 + Math.floor(k / 100) % 100 - Math.floor(e.day / 100) % 100;
    return p.every === "month" ? months % p.n === 0 : months % (12 * p.n) === 0;
}
// Every day it is on, between two days.
function occurrences(e, first, last) {
    if (!e.rep)
        return falls(e, e.day) ? [e.day] : [];
    const out = [];
    const end = dayNumber(e.rep.until ? Math.min(last, e.rep.until) : last);
    for (let n = dayNumber(Math.max(first, e.day)); n <= end; n++) {
        const k = dayKey(n);
        if (falls(e, k))
            out.push(k);
    }
    return out;
}
function listed(a) { return a.length < 2 ? a.join("") : a.slice(0, -1).join(", ") + " and " + a[a.length - 1]; }
function often(p) {
    if (!p)
        return "";
    const every = p.every === "week" ? (p.n > 1 ? "Every " + p.n + " weeks, " : "Every ") + listed(p.days.map(d => weekdays[d])) : p.n > 1 ? "Every " + p.n + " " + p.every + "s" : "Every " + p.every;
    return every + (p.until ? ", until " + dateOf(p.until).getDate() + " " + ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][Math.floor(p.until / 100) % 100 - 1] + " " + Math.floor(p.until / 10000) : "");
}

// "18:30", "1830", "18h30", "18h", "6:30 pm" as minutes, or -1.
function readTime(text) {
    const m = String(text).trim().toLowerCase().match(/^(\d{1,2})(?:[:h. ]?(\d{2}))?h?\s*(am|pm)?$/);
    if (!m)
        return -1;
    let h = Number(m[1]);
    if (m[3] && (h < 1 || h > 12))
        return -1;
    if (m[3] === "pm" && h < 12)
        h += 12;
    if (m[3] === "am" && h === 12)
        h = 0;
    return h < 24 && Number(m[2] || 0) < 60 ? h * 60 + Number(m[2] || 0) : -1;
}
// "18:00-19:30 Gym every Tuesday and Thursday": { title, minutes, end, rep }.
function readEvent(text, day) {
    let t = " " + String(text || "").replace(/\s+/g, " ").trim() + " ";
    let rep = null, a = -1, b = -1;
    const names = { monday: 0, tuesday: 1, wednesday: 2, thursday: 3, friday: 4, saturday: 5, sunday: 6, lundi: 0, mardi: 1, mercredi: 2, jeudi: 3, vendredi: 4, samedi: 5, dimanche: 6 };
    const units = { day: "day", week: "week", month: "month", year: "year", jour: "day", semaine: "week", moi: "month", mois: "month", an: "year" };
    const any = Object.keys(names).join("|");
    let m = t.match(new RegExp("\\s(?:every|each|tous les|chaque)\\s((?:(?:" + any + ")s?(?:\\s?,\\s?|\\s(?:and|et)\\s)?)+)(?=\\s)", "i"));
    if (m) {
        rep = { every: "week", n: 1, days: m[1].toLowerCase().match(new RegExp(any, "g")).map(x => names[x]) };
        t = t.replace(m[0], "");
    } else if ((m = t.match(/\s(?:every|each|tous les|toutes les|chaque)\s(?:(\d{1,2})\s)?(day|week|month|year|jour|semaine|mois|an)s?(?=\s)/i))) {
        rep = { every: units[m[2].toLowerCase()], n: Number(m[1] || 1), days: [] };
        t = t.replace(m[0], "");
    }
    const time = "(\\d{1,2}(?::\\d{2}|h\\d{2}|h))";
    if ((m = t.match(new RegExp("\\s" + time + "\\s?(?:-|\u2013|to|\u00e0)\\s?" + time + "(?=\\s)", "i")))) {
        a = readTime(m[1]);
        b = readTime(m[2]);
        if (b === 0)
            b = 1440;
    } else if ((m = t.match(new RegExp("\\s" + time + "(?=\\s)", "i")))) {
        a = readTime(m[1]);
    }
    if (a >= 0)
        t = t.replace(m[0], "");
    // A repeat on certain days starts on the first of them.
    rep = clean(rep, day);
    let start = day;
    while (rep && rep.every === "week" && !rep.days.includes(weekday(start)))
        start = dayKey(dayNumber(start) + 1);
    return { title: t.trim(), day: start, minutes: a, end: a < 0 ? -1 : b > a ? b : Math.min(1440, a + 60), rep: rep };
}

// What saving a changed event comes down to: the items to write. "which" says
// what a repeated one means: one, later or all. draft.on is the day you opened.
function savedEvent(item, draft, which, fresh) {
    const body = { kind: "event", title: String(draft.title || "").replace(/\s+/g, " ").trim().slice(0, 300) || "Event", tag: draft.tag, note: String(draft.note || "").trim().slice(0, 4000),
        minutes: draft.minutes, end: draft.minutes < 0 ? -1 : Math.max(draft.minutes + 5, Math.min(1440, draft.end)) };
    const alone = (rep, id) => Object.assign({}, body, { id: id, day: draft.day, rep: clean(rep, draft.day), skip: [] });
    if (!item)
        return [alone(draft.rep, fresh)];
    if (!item.rep)
        return [Object.assign({}, item, alone(draft.rep, item.id))];
    if (which === "one")
        return [Object.assign({}, item, { skip: (item.skip || []).concat([draft.on]) }), alone(null, fresh)];
    if (which === "later" && draft.on > item.day)
        return [Object.assign({}, item, { rep: Object.assign({}, item.rep, { until: dayKey(dayNumber(draft.on) - 1) }) }), alone(draft.rep, fresh)];
    if (!draft.rep)
        return [Object.assign({}, item, alone(null, item.id))];
    // All of them move by as many days as this one did.
    const by = dayNumber(draft.day) - dayNumber(draft.on);
    const move = k => dayKey(dayNumber(k) + by);
    const day = move(item.day);
    const rep = Object.assign({}, draft.rep, { days: Array.from(draft.rep.days || []).map(d => ((d + by) % 7 + 7) % 7) });
    return [Object.assign({}, item, body, { day: day, rep: clean(rep, day), skip: (item.skip || []).map(move) })];
}
// The same for deleting: { put: [], drop: id or "" }.
function erasedEvent(item, on, which) {
    if (item.rep && which === "one")
        return { put: [Object.assign({}, item, { skip: (item.skip || []).concat([on]) })], drop: "" };
    if (item.rep && which === "later" && on > item.day)
        return { put: [Object.assign({}, item, { rep: Object.assign({}, item.rep, { until: dayKey(dayNumber(on) - 1) }) })], drop: "" };
    return { put: [], drop: item.id };
}
// Events at the same time stand side by side: adds lane and lanes to each.
function lanes(events) {
    const sorted = events.map(e => ({ event: e, a: e.minutes, b: Math.max(e.minutes + 25, e.end > 0 ? e.end : e.minutes + 60), lane: 0, lanes: 1 })).sort((x, y) => x.a - y.a || y.b - x.b);
    let group = [], until = -1;
    const close = () => { const n = Math.max(1, ...group.map(x => x.lane + 1)); group.forEach(x => x.lanes = n); group = []; };
    for (const x of sorted) {
        if (x.a >= until)
            close();
        while (group.some(o => o.lane === x.lane && o.b > x.a))
            x.lane++;
        group.push(x);
        until = Math.max(until, x.b);
    }
    close();
    return sorted;
}
