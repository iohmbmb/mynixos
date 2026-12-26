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
    readonly property bool festive: Config.holidays !== ""
    readonly property var calendars: ["Mine"].concat(festive ? ["Holidays"] : []).concat(sources.map(c => c.name))
    function colour(name) {
        const i = Math.max(0, calendars.indexOf(name));
        return [Theme.accent, Theme.second, Theme.warn, "#B9C98F", "#B7A6E0"][i % 5];
    }
    function visible(name) { return !Settings.hiddenCalendars.includes(name); }
    function toggle(name) {
        Settings.hiddenCalendars = visible(name) ? Settings.hiddenCalendars.concat([name]) : Settings.hiddenCalendars.filter(n => n !== name);
    }
    function on(date) { return (days[Logic.key(date)] ?? []).filter(e => visible(e.calendar)); }
    function add(date, title, minutes) {
        if (title.trim() !== "")
            Shared.put({ kind: "event", day: Logic.key(date), title: title.trim(), minutes: minutes ?? -1 });
    }
    function remove(event) { Shared.drop(event.id); }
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
        const put = (e, calendar) => (out[e.day] = out[e.day] ?? []).push({
            day: e.day, title: e.title, minutes: e.minutes, time: clock(e.minutes), calendar: calendar, id: e.id ?? ""
        });
        for (const e of Shared.of("event"))
            put({ day: e.day, title: e.title, minutes: e.minutes ?? -1, id: e.id }, "Mine");
        if (festive)
            for (let y = now.getFullYear() - 1; y <= now.getFullYear() + 2; y++)
                for (const e of Logic.holidays(y, Config.holidays))
                    put({ day: e.day, title: e.title, minutes: -1 }, "Holidays");
        for (const name in feeds)
            for (const e of Logic.parseIcs(feeds[name], from, to))
                put(e, name);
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
        function onHolidaysChanged() { Qt.callLater(root.rebuild); }
        function onClock24Changed() { Qt.callLater(root.rebuild); }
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
