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

    readonly property var calendars: ["Mine"].concat(Config.calendars.map(c => c.name))
    function colour(name) {
        const i = Math.max(0, calendars.indexOf(name));
        return [Theme.accent, Theme.second, Theme.warn, "#B9C98F", "#B7A6E0"][i % 5];
    }
    function visible(name) { return !Settings.hiddenCalendars.includes(name); }
    function toggle(name) {
        Settings.hiddenCalendars = visible(name) ? Settings.hiddenCalendars.concat([name]) : Settings.hiddenCalendars.filter(n => n !== name);
    }
    function on(date) { return (days[Logic.key(date)] ?? []).filter(e => visible(e.calendar)); }
    function add(date, title) {
        if (title.trim() !== "")
            Settings.events = Settings.events.concat([{ day: Logic.key(date), title: title.trim() }]);
    }
    function remove(event) {
        let gone = false;
        Settings.events = Settings.events.filter(e => {
            const hit = !gone && e.day === event.day && e.title === event.title;
            gone = gone || hit;
            return !hit;
        });
    }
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
            day: e.day, title: e.title, minutes: e.minutes, time: clock(e.minutes), calendar: calendar
        });
        for (const e of Settings.events)
            put({ day: e.day, title: e.title, minutes: -1 }, "Mine");
        for (const name in feeds)
            for (const e of Logic.parseIcs(feeds[name], from, to))
                put(e, name);
        for (const d in out)
            out[d].sort((a, b) => a.minutes - b.minutes);
        days = out;
    }

    function load() {
        for (const c of Config.calendars) {
            const request = new XMLHttpRequest();
            request.onreadystatechange = () => {
                if (request.readyState !== XMLHttpRequest.DONE)
                    return;
                const good = request.status === 200 && request.responseText.includes("BEGIN:VCALENDAR");
                // The address is private, so it never goes in the log.
                root.problems = Object.assign({}, root.problems, { [c.name]: good ? "" : "Could not load" });
                if (good) {
                    root.feeds = Object.assign({}, root.feeds, { [c.name]: request.responseText });
                    root.rebuild();
                }
            };
            request.open("GET", c.url.replace(/^webcal:/, "https:"));
            request.send();
        }
    }

    Connections {
        target: Settings
        function onEventsChanged() { root.rebuild(); }
    }
    Connections {
        target: Config
        function onCalendarsChanged() { root.feeds = {}; root.rebuild(); root.load(); }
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
