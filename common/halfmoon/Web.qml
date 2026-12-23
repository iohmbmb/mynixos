pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Web search for the assistant, through SearXNG: a search engine that runs on
// this computer and asks the others for you, without an account.
Singleton {
    id: root

    // Only pages from its own results, or links you typed, may be opened. So a
    // page cannot make it send something to an address of its choice.
    property var known: ({})          // url -> title
    property var used: []             // [{ title, url }] for the answer being written
    property bool personal: false     // the chat holds something of yours: ask before searching

    function forget() {
        known = {};
        used = [];
        personal = false;
    }
    function learn(text) {
        for (const url of text.match(/https?:\/\/[^\s<>"')\]]+/g) ?? [])
            known = Object.assign({}, known, { [url.replace(/[.,;:!?]+$/, "")]: "" });
    }
    function site(url) { return String(url).replace(/^https?:\/\/(www\.)?/i, "").split(/[\/?#]/)[0]; }

    function search(query, recent, done) {
        const r = new XMLHttpRequest();
        let over = false;
        const end = text => {
            if (over)
                return;
            over = true;
            late.stop();
            done(text);
        };
        late.end = () => {
            end("Error: the search took too long");
            r.abort();
        };
        late.restart();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE)
                return;
            if (r.status !== 200) {
                end(r.status === 403 ? "Error: the search engine at " + Config.searchUrl + " does not allow programs. JSON must be in its formats"
                    : "Error: the search engine is not running at " + Config.searchUrl);
                return;
            }
            let found = null;
            try { found = JSON.parse(r.responseText); } catch (e) {}
            const list = (found?.results ?? []).filter(x => /^https?:\/\//i.test(x.url ?? "")).slice(0, 6);
            if (list.length === 0) {
                end("Nothing was found. Try other words.");
                return;
            }
            const more = {};
            for (const x of list)
                more[x.url] = Logic.oneLine(x.title, 120);
            known = Object.assign({}, known, more);
            for (const x of list.slice(0, 3))
                use(x.url);
            Ollama.outside = true;
            end(list.map((x, i) => (i + 1) + ". " + Logic.oneLine(x.title, 120) + "\n" + x.url + "\n"
                + (x.publishedDate ? "(" + String(x.publishedDate).slice(0, 10) + ") " : "") + Logic.oneLine(x.content, 300)).join("\n\n"));
        };
        r.open("GET", Config.searchUrl.replace(/\/+$/, "") + "/search?format=json&q=" + encodeURIComponent(query) + (recent ? "&time_range=" + recent : ""));
        r.send();
    }
    function use(url) {
        if (!used.some(u => u.url === url))
            used = used.concat([{ title: known[url] || site(url), url: url }]);
    }
    Timer {
        id: late
        property var end: () => {}
        interval: 20000
        onTriggered: end()
    }

    function read(url, done) {
        if (reader.running) {
            done("Error: another page is still being read");
            return;
        }
        reader.url = url;
        reader.done = done;
        reader.command = ["bash", Quickshell.shellPath("scripts/page.sh"), url];
        reader.running = true;
    }
    Process {
        id: reader
        property string url: ""
        property var done: null
        stdout: StdioCollector {
            onStreamFinished: {
                const cut = text.indexOf("\n");
                const kind = text.slice(0, cut);
                const page = kind === "html" ? Logic.pageText(text.slice(cut + 1)) : text.slice(cut + 1).trim();
                const done = reader.done;
                reader.done = null;
                if (!done)
                    return;
                if (cut < 1 || kind === "error" || page === "") {
                    done("Error: " + (kind === "error" ? page : "there is no text on this page"));
                    return;
                }
                Ollama.outside = true;
                // What was really read comes first in the list of sources.
                root.used = [{ title: root.known[reader.url] || root.site(reader.url), url: reader.url }].concat(root.used.filter(u => u.url !== reader.url));
                done(page.length > 7000 ? page.slice(0, 7000) + "\n[The page goes on]" : page);
            }
        }
    }
}
