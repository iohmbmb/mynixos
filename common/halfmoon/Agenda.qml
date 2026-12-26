pragma Singleton
import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Events you add here, plus any calendar that offers an .ics address
// (Google, Outlook, Nextcloud, iCloud...).
Singleton {
    id: root

    property var feeds: ({})      // name -> raw text
    property var problems: ({})   // name -> message
    property var days: ({})       // 20261223 -> [{ title, time, minutes, calendar }]

    // From config.json, then those connected in the Calendar window.
    readonly property var feedsOwn: {
        // Two computers may have connected one of the same name.
        const seen = Config.calendars.map(c => c.name);
        return Shared.of("feed").sort((a, b) => a.id < b.id ? -1 : 1).map(f => {
            let name = f.name;
            for (let n = 2; seen.includes(name); n++)
                name = f.name + " " + n;
            seen.push(name);
            return { id: f.id, name: name, url: f.url };
        });
    }
    readonly property var sources: Config.calendars.concat(feedsOwn)
    // Your own events carry a tag. They travel with the events, see Shared.qml.
    readonly property var tags: Logic.tags(Shared.of("tag"))
    readonly property var calendars: tags.map(t => t.name).concat(["Mine", "Holidays"]).concat(sources.map(c => c.name))
    function tagOf(id) { return tags.find(t => t.id === id) ?? tags[0]; }
    function shade(i) { return [Theme.accent, Theme.second, Theme.warn, "#B9C98F", "#B7A6E0", "#E6C778", "#E08FA8", "#7FC4B8"][i] ?? Theme.accent; }
    function newTag() {
        const used = tags.map(t => t.colour);
        const id = Shared.fresh();
        Shared.put({ id: id, kind: "tag", name: "New tag", colour: Math.max(0, [0, 1, 2, 3, 4, 5, 6, 7].findIndex(i => !used.includes(i))), made: Date.now() });
        return id;
    }
    function changeTag(id, what) {
        if (!tags.some(x => x.id === id))
            return;
        const t = tagOf(id);
        const next = { name: String(what.name ?? t.name).trim() || t.name, colour: what.colour ?? t.colour };
        if (next.name !== t.name || next.colour !== t.colour)
            Shared.put(Object.assign({ kind: "tag" }, Shared.items[id] ?? {}, next, { id: id === "mine" ? "tag-mine" : id }));
    }
    // An event whose tag is gone shows up under your first one.
    function removeTag(id) {
        if (id === "mine")
            return;
        Settings.hiddenCalendars = Settings.hiddenCalendars.filter(n => n !== tagKey(id));
        Shared.drop(id);
    }
    // Connected calendars
    function number(name) { return 1 + Math.max(0, sources.findIndex(c => c.name === name)) % 5; }
    function colour(name) { return shade(number(name)); }
    function paint(event) { return event.shade < 0 ? Theme.dim : shade(event.shade); }

    // What each one is hidden by: a tag by itself, a calendar by its name.
    function tagKey(id) { return id === "mine" ? "Mine" : "tag:" + id; }
    function visible(key) { return !Settings.hiddenCalendars.includes(key); }
    function toggle(key) {
        Settings.hiddenCalendars = visible(key) ? Settings.hiddenCalendars.concat([key]) : Settings.hiddenCalendars.filter(n => n !== key);
    }
    function on(date) { return (days[Logic.key(date)] ?? []).filter(e => visible(e.key)); }
    // ---- Your own events, see savedEvent() in lib/logic.js
    function item(id) {
        const x = Shared.items[id];
        return x && !x.gone && x.kind === "event" ? x : null;
    }
    function add(date, title, minutes, tag) {
        if (title.trim() !== "")
            save({ day: Logic.key(date), title: title, minutes: minutes ?? -1, end: (minutes ?? -1) < 0 ? -1 : minutes + 60, tag: tag ?? "mine", note: "", rep: null }, "");
    }
    function save(draft, which) {
        const old = item(draft.id ?? "");
        for (const x of Logic.savedEvent(old, draft, which, Shared.fresh()))
            Shared.put(x);
        // A hidden tag would hide what you just saved.
        const key = tagKey(tagOf(draft.tag).id);
        if (!visible(key))
            toggle(key);
    }
    function erase(id, on, which) {
        const old = item(id);
        if (!old)
            return;
        const what = Logic.erasedEvent(old, on, which);
        for (const x of what.put)
            Shared.put(x);
        if (what.drop !== "")
            Shared.drop(what.drop);
    }
    function span(minutes, end) { return minutes < 0 ? "All day" : clock(minutes) + (end > minutes ? " to " + clock(end % 1440) : ""); }
    function clock(minutes) {
        if (minutes < 0)
            return "All day";
        const h = Math.floor(minutes / 60);
        const m = String(minutes % 60).padStart(2, "0");
        return Config.clock24 ? String(h).padStart(2, "0") + ":" + m : (h % 12 || 12) + ":" + m + (h < 12 ? " AM" : " PM");
    }

    function rebuild() {
        const now = new Date();
        const from = new Date(now.getFullYear(), now.getMonth() - 6, 1);
        const to = new Date(now.getFullYear() + 1, now.getMonth() + 1, 1);
        const out = {};
        const put = (e, more) => (out[e.day] = out[e.day] ?? []).push(Object.assign({
            day: e.day, title: e.title, minutes: e.minutes, end: e.end ?? -1, time: span(e.minutes, e.end ?? -1), id: "", tag: "", own: false, often: "", note: ""
        }, more));
        for (const e of Shared.of("event")) {
            const t = tagOf(e.tag);
            const rep = Logic.clean(e.rep, e.day);
            const one = { day: e.day, rep: rep, skip: Array.isArray(e.skip) ? e.skip : [] };
            for (const day of Logic.occurrences(one, (now.getFullYear() - 1) * 10000 + 101, (now.getFullYear() + 2) * 10000 + 1231))
                put({ day: day, title: e.title, minutes: e.minutes ?? -1, end: e.end ?? -1 }, { often: Logic.often(rep), note: typeof e.note === "string" ? e.note : "", id: e.id, tag: t.id, own: true, calendar: t.name, key: tagKey(t.id), shade: t.colour });
        }
        for (const e of Holidays.between(now.getFullYear() - 1, now.getFullYear() + 2))
            put({ day: e.day, title: e.title, minutes: -1 }, { calendar: e.where.join(", "), key: "Holidays", shade: -1 });
        for (const name in feeds)
            for (const e of Logic.parseIcs(feeds[name], from, to))
                put(e, { calendar: name, key: name, shade: number(name) });
        for (const d in out)
            out[d].sort((a, b) => a.minutes - b.minutes);
        days = out;
    }

    // Calls back with the calendar's text, or with "" and what went wrong.
    // The address is private, so it never goes in the log.
    function fetch(url, done) {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            if (request.status === 0)
                done("", "No answer. Check the address and your connection");
            else if (request.status !== 200)
                done("", "The service refused this address (" + request.status + ")");
            else if (!request.responseText.includes("BEGIN:VCALENDAR"))
                done("", "This address opens a web page, not a calendar");
            else
                done(request.responseText, "");
        };
        request.open("GET", url.trim().replace(/^webcal:/i, "https:"));
        request.send();
    }
    function load() {
        for (const c of sources) {
            fetch(c.url, (text, problem) => {
                if (!sources.some(s => s.name === c.name && s.url === c.url))
                    return;
                problems = Object.assign({}, problems, { [c.name]: problem });
                if (text !== "") {
                    feeds = Object.assign({}, feeds, { [c.name]: text });
                    rebuild();
                }
            });
        }
    }

    function freeName(wanted) {
        const name = wanted.trim() || "Calendar";
        let free = name;
        for (let n = 2; calendars.includes(free); n++)
            free = name + " " + n;
        return free;
    }
    // Only kept once it has really answered.
    function connect(name, url, done) {
        if (!/^(https?|webcal):\/\/\S+$/i.test(url.trim())) {
            done("Paste the whole address, starting with https:// or webcal://");
            return;
        }
        if (sources.some(c => c.url === url.trim())) {
            done("This calendar is already connected");
            return;
        }
        fetch(url, (text, problem) => {
            if (problem === "")
                Shared.put({ kind: "feed", name: freeName(name), url: url.trim() });
            done(problem);
        });
    }
    function disconnect(name) {
        Settings.hiddenCalendars = Settings.hiddenCalendars.filter(n => n !== name);
        for (const f of feedsOwn.filter(c => c.name === name))
            Shared.drop(f.id);
    }
    function restart() {
        const kept = {};
        for (const c of sources)
            if (feeds[c.name])
                kept[c.name] = feeds[c.name];
        feeds = kept;
        rebuild();
        load();
    }

    // Only when the connected ones really changed, not at every event.
    readonly property string connected: JSON.stringify(feedsOwn)
    onConnectedChanged: Qt.callLater(restart)
    Connections {
        target: Shared
        function onItemsChanged() { Qt.callLater(root.rebuild); }
    }
    Connections {
        target: Config
        function onCalendarsChanged() { Qt.callLater(root.restart); }
        function onClock24Changed() { Qt.callLater(root.rebuild); }
    }
    Connections {
        target: Holidays
        function onChanged() { Qt.callLater(root.rebuild); }
    }
    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.load()
    }
    Component.onCompleted: {
        rebuild();
        load();
    }
}
