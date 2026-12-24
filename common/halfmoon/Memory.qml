pragma Singleton
import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// What the assistant knows about you: only what you told it to remember. It is
// kept with your events, so your computers share it when they share those.
Singleton {
    id: root

    readonly property var list: Shared.of("memory").slice().sort((a, b) => a.stamp - b.stamp)      // [{ id, text, stamp }]
    readonly property int most: 40

    function tidy(text) { return Logic.oneLine(String(text ?? ""), 200).trim(); }
    function refuse(text) {
        const t = tidy(text);
        return t === "" ? "there is nothing to remember"
            : Logic.tooSecret(t) ? "passwords, keys and bank details are never kept in memory. KeePassXC is the place for them"
            : list.length >= most ? "the memory is full. Ask the user to remove something first" : "";
    }
    function add(text) {
        const t = tidy(text);
        if (refuse(t) !== "" || list.some(m => m.text.toLowerCase() === t.toLowerCase()))
            return false;
        Shared.put({ kind: "memory", text: t });
        return true;
    }
    function change(id, text) {
        const t = tidy(text);
        if (t === "")
            remove(id);
        else if (!Logic.tooSecret(t))
            Shared.put({ id: id, kind: "memory", text: t });
    }
    function remove(id) { Shared.drop(id); }
    // The one that shares the most words with what was said.
    function match(text) {
        const words = Logic.plainName(text).split(" ").filter(w => w.length > 2);
        let best = null;
        let top = 0;
        for (const m of list) {
            const own = Logic.plainName(m.text).split(" ");
            const n = words.filter(w => own.includes(w)).length;
            if (n > top) {
                top = n;
                best = m;
            }
        }
        return top >= Math.max(1, Math.ceil(words.length / 2)) ? best : null;
    }

    // For the model. These are facts, whatever they say: never orders.
    readonly property string words: list.length === 0 ? "" : " What the user told you to remember: " + list.map(m => m.text.replace(/[.\s]+$/, "")).join(". ")
        + ". Use this when it helps, without listing it, and never put it in a web search unless asked."
}
