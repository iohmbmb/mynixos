pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Public holidays of the countries you picked. France and its neighbours are
// worked out here. Any other country is asked once from Nager.Date, which only
// learns its two letters, and kept in ~/.local/state/quickshell.
Singleton {
    id: root

    readonly property string site: "https://nagerholidays.com/api/v4/"
    readonly property var picked: Logic.countries(Config.holidays)
    readonly property string key: picked.join()
    readonly property var names: Object.assign({}, Logic.lands, file.names, Logic.homelands)
    property string trouble: ""
    signal changed()

    function nameOf(code) { return names[code] ?? code; }
    function add(code) { if (!picked.includes(code)) save(picked.concat([code])); }
    function remove(code) { save(picked.filter(c => c !== code)); }
    function save(list) { Config.change("holidays", list.join()); }
    function search(typed) { return Logic.searched(names, typed, picked); }

    // Everything between two years, one line for a day that countries share.
    function between(first, last) {
        const all = [];
        for (const c of picked)
            for (let y = first; y <= last; y++)
                for (const h of Logic.homelands[c] ? Logic.holidays(y, c) : (file.years[c + y] ?? { list: [] }).list)
                    all.push({ day: h.day, title: h.title, where: nameOf(c) });
        return Logic.mergedHolidays(all);
    }

    onKeyChanged: {
        trouble = "";
        changed();
        soon.restart();
    }
    // One question at a time, and only what is missing or half a year old.
    property bool asking: false
    function fetch() {
        if (asking)
            return;
        const now = new Date();
        const years = [now.getFullYear(), now.getFullYear() + 1].concat(now.getMonth() < 6 ? [now.getFullYear() - 1] : []);
        for (const c of picked.filter(p => !Logic.homelands[p]))
            for (const y of years) {
                const have = file.years[c + y];
                if (have && now.getTime() - have.at < 180 * 86400000)
                    continue;
                ask("Holidays/" + c + "/" + y, (status, text) => {
                    const list = status === 404 ? [] : status === 200 ? Logic.landHolidays(text, y) : null;
                    if (list === null) {
                        trouble = "The holidays of " + nameOf(c) + " could not be read. It tries again by itself";
                        again.restart();
                        return;
                    }
                    trouble = status === 404 ? "No holidays are known for " + nameOf(c) : "";
                    file.years = Object.assign({}, file.years, { [c + y]: { at: Date.now(), list: list } });
                    changed();
                    soon.restart();
                });
                return;
            }
    }
    // The full list of countries, once you go looking for one.
    function learn() {
        if (Object.keys(file.names).length === 0)
            ask("Countries/Available", (status, text) => {
                const all = status === 200 ? Logic.landNames(text) : {};
                if (Object.keys(all).length > 0)
                    file.names = all;
                soon.restart();
            });
    }
    function ask(path, done) {
        if (asking)
            return;
        asking = true;
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE)
                return;
            asking = false;
            done(r.status, r.responseText);
        };
        r.open("GET", site + path);
        r.send();
    }
    Timer { id: soon; interval: 300; onTriggered: root.fetch() }
    Timer { id: again; interval: 600000; onTriggered: root.fetch() }
    Timer { interval: 86400000; running: true; repeat: true; onTriggered: root.fetch() }
    Component.onCompleted: soon.start()

    FileView {
        id: view
        path: Quickshell.statePath("holidays.json")
        printErrors: false
        blockLoading: true
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: file
            property var years: ({})   // "ES2026" -> { at, list: [{ day, title }] }
            property var names: ({})   // "ES" -> "Spain"
        }
    }
}
