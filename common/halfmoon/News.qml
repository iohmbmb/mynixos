pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "lib/logic.js" as Logic
import "lib/news.js" as Paper

// Your daily paper. Once a day it reads the papers you chose, picks a few events,
// and lets a model write them down from those texts alone. The model gets no
// tools here, so nothing in an article can make it do something.
// What was made is kept in ~/.local/state/quickshell/news.json.
Singleton {
    id: root

    // ---- What you chose, see NewsPaper.qml
    readonly property var mine: Settings.news
    readonly property bool on: !mine.off
    readonly property int at: mine.at ?? 450
    readonly property int many: mine.many ?? 7
    readonly property string background: mine.background ?? "new"      // always, new or never
    readonly property string writer: Cloud.saved.includes(mine.writer) && Settings.cloudModels[mine.writer] ? mine.writer : ""
    readonly property var subjects: Paper.subjects.filter(s => mine.subjects?.[s] ?? ["World", "France", "Tech", "Something good"].includes(s))
    readonly property var allPapers: Paper.papers.concat(mine.added ?? [])
    readonly property var papers: allPapers.filter(p => subjects.includes(p.subject))
    readonly property var used: papers.filter(p => !(mine.without ?? []).includes(p.url))
    function set(what) { Settings.news = Object.assign({}, mine, what); }
    function subject(name, yes) { set({ subjects: Object.assign({}, mine.subjects, { [name]: yes }) }); }
    function usePaper(url, yes) { set({ without: (mine.without ?? []).filter(u => u !== url).concat(yes ? [] : [url]) }); }
    function dropPaper(url) { set({ added: (mine.added ?? []).filter(p => p.url !== url) }); }

    // ---- Today's paper
    readonly property string day: file.day
    readonly property var stories: file.stories
    readonly property int left: stories.filter(s => !file.read[s.id]).length
    readonly property real share: stories.length > 0 ? 1 - left / stories.length : 0
    readonly property string title: day === "" ? "" : new Date(day + "T12:00:00").toLocaleDateString(Qt.locale("en_GB"), "dddd")
    readonly property string by: file.by
    readonly property var following: file.following
    function isRead(s) { return !!file.read[s.id]; }
    function finish(s) { file.read = Object.assign({}, file.read, { [s.id]: true }); }
    function follows(s) { return following.some(f => f.id === s.thread); }
    function follow(s) {
        file.following = follows(s) ? following.filter(f => f.id !== s.thread)
            : following.concat([{ id: s.thread, title: s.title, words: Paper.words(s.title + " " + s.now), now: s.now, day: day }]);
    }

    // ---- Nival brings it, see NewsBring.qml
    property bool waiting: false
    readonly property bool here: waiting && !Pal.hidden && !Pal.out && !Pal.away && !Pal.working && !Settings.silent && !Ui.newsWindow
    onHereChanged: if (here) leaving.restart()
    Timer { id: leaving; interval: 45000; onTriggered: if (root.here) root.waiting = false }
    function open() {
        waiting = false;
        Ui.newsWindow = true;
    }

    // ---- When
    property string phase: ""          // read or write, while a paper is being made
    property int done_: 0
    property int todo: 0
    property string trouble: ""
    property real notBefore: 0
    readonly property real born: Date.now()
    readonly property bool charger: writer === "" && Ollama.slow && UPower.onBattery
    readonly property string state_: phase === "read" ? "Reading the papers" : phase === "write" ? "Writing story " + (done_ + 1) + " of " + todo : trouble
    function today() { return Qt.formatDate(new Date(), "yyyy-MM-dd"); }
    Timer {
        interval: 60000
        running: root.on
        repeat: true
        onTriggered: {
            const now = new Date();
            if (root.phase !== "" || file.day === root.today() || now.getHours() * 60 + now.getMinutes() < root.at || Date.now() < root.notBefore || Pal.away)
                return;
            // Ollama may still be starting with the computer.
            if (root.writer === "" && (!Ollama.reachable || Ollama.own === "") && Date.now() - root.born < 600000)
                return;
            // On a processor this is hard work, so it waits for the charger.
            if (root.charger)
                root.trouble = "Today's paper waits for the charger";
            else
                root.make();
        }
    }

    // ---- Making one
    property var ticket: null
    property var found: []
    property var broken: ({})          // name -> why a paper gave nothing
    function stop() {
        ticket = null;
        if (phase === "write") {
            // A story still being written is dropped.
            if (writing.running)
                writing.end();
            rest();
        }
        phase = "";
        fetcher.queue = [];
        writing.stop();
    }
    // The paper is done, so the model leaves the memory at once. Not while you use
    // the assistant: then it leaves by itself, a while after your last question.
    property string wrote: ""
    function rest() {
        if (wrote !== "" && !Ollama.busy && !Ui.assistant)
            Ollama.unload(wrote);
        wrote = "";
    }
    // Every article about a story, so that none of them returns as news tomorrow.
    function urls(s) { return s.urls ?? s.papers.map(p => p.url); }
    function make() {
        if (phase !== "" || used.length === 0)
            return;
        const t = {};
        ticket = t;
        phase = "read";
        trouble = "";
        done_ = 0;
        found = [];
        broken = {};
        const all = used.slice();
        // Not what an earlier paper told, unless this one takes the place of today's.
        const before = file.day === today() ? file.used.filter(u => !stories.some(s => urls(s).includes(u))) : file.used;
        const next = () => {
            if (ticket !== t)
                return;
            if (all.length === 0) {
                choose(t);
                return;
            }
            const p = all.shift();
            fetch(p.url, (text, problem) => {
                if (ticket !== t)
                    return;
                const got = problem === "" ? Paper.parse(text, Logic.pageText).items : [];
                // Some subjects have news every day, others every week.
                const oldest = Date.now() - (["World", "France", "Tech", "Business", "Sport"].includes(p.subject) ? 36 : 24 * 8) * 3600000;
                const fresh = got.filter(a => (a.at === 0 || a.at > oldest) && !before.includes(a.url) && !/horoscope|astrology/i.test(a.title) && !/\/(video|videos|live|liveblog|podcasts?|gallery|in-pictures)\//i.test(a.url)
                    && (p.subject === "Sport" || !/\/(sports?|football)\//i.test(a.url)));
                if (got.length === 0)
                    broken = Object.assign({}, broken, { [p.url]: problem !== "" ? problem : "There is no news feed at this address" });
                found = found.concat(fresh.slice(0, 25).map((a, i) => Object.assign({}, a, { paper: p.name.split(",")[0], subject: p.subject, place: i })));
                next();
            });
        };
        next();
    }
    function choose(t) {
        const picked = Paper.choose(Paper.groups(found), subjects, many, following);
        found = [];
        if (picked.length === 0) {
            fail("No paper could be read. It tries again by itself");
            return;
        }
        todo = picked.length;
        phase = "write";
        const out = [];
        const next = () => {
            if (ticket !== t)
                return;
            if (picked.length === 0) {
                publish(out);
                return;
            }
            const g = picked.shift();
            gather(t, g, texts => {
                const end = got => {
                    const s = got ?? Paper.asIs(texts);
                    s.id = today() + "-" + out.length;
                    s.subject = g.subject;
                    s.thread = g.thread?.id ?? Shared.fresh();
                    s.again = !!g.thread;
                    s.texts = texts;
                    const papers = {};
                    s.papers = g.articles.filter(a => !papers[a.paper] && (papers[a.paper] = true)).slice(0, 6).map(a => ({ name: a.paper, url: a.url }));
                    s.urls = g.articles.map(a => a.url);
                    out.push(s);
                    done_ = out.length;
                    next();
                };
                // Once more if the answer was of no use, then the paper's own words.
                write(t, Paper.order(texts, g.thread?.now ?? ""), true, reply => {
                    const got = reply === null ? null : Paper.readStory(reply, texts);
                    if (got || reply === null)
                        end(got);
                    else
                        write(t, Paper.order(texts, g.thread?.now ?? ""), true, again => end(again === null ? null : Paper.readStory(again, texts)));
                });
            });
        };
        next();
    }
    // The articles themselves, from up to three papers.
    function gather(t, g, done) {
        const papers = {};
        const some = g.articles.filter(a => !papers[a.paper] && (papers[a.paper] = true)).slice(0, 3);
        const each = [0, 7500, 4000, 2800][some.length];
        const texts = [];
        const next = () => {
            if (ticket !== t)
                return;
            if (texts.length === some.length) {
                done(texts);
                return;
            }
            const a = some[texts.length];
            const keep = body => {
                const whole = body.length > a.text.length + 200 ? body : a.text;
                texts.push({ paper: a.paper, title: a.title, text: whole.slice(0, each) });
                next();
            };
            if (a.body.length > 1200)
                keep(a.body);
            else
                fetch(a.url, (page, problem, kind) => keep(problem === "" ? (kind === "html" ? Logic.pageText(page) : "") : a.body));
        };
        next();
    }
    function publish(out) {
        const day = today();
        const kept = {};
        for (const s of out)
            kept[s.thread] = s;
        file.used = out.reduce((all, s) => all.concat(urls(s)), []).concat(file.used).slice(0, 400);
        // What you follow moves along, and is let go after a month of silence.
        file.following = following.map(f => kept[f.id] ? { id: f.id, title: f.title, words: Paper.words(f.title + " " + kept[f.id].title + " " + kept[f.id].now), now: kept[f.id].now, day: day } : f)
            .filter(f => Date.parse(day) - Date.parse(f.day) < 31 * 86400000);
        file.read = {};
        file.by = out.every(s => s.raw) ? "" : writer !== "" ? Cloud.find(writer).name : "this computer";
        file.stories = out;
        file.day = day;
        answers = {};
        stop();
        trouble = out.every(s => s.raw) ? "Your model did not answer, so these are the papers' own words" : "";
        waiting = true;
    }
    function fail(why) {
        stop();
        trouble = why;
        notBefore = Date.now() + 600000;
    }

    // ---- Asking about a story, from the same texts
    property var answers: ({})         // id -> { question, text }
    function ask(s, question) {
        const q = question.trim().slice(0, 300);
        if (q === "" || phase !== "" || answers[s.id]?.text === "")
            return;
        const tell = text => answers = Object.assign({}, answers, { [s.id]: { question: q, text: text } });
        tell("");
        write(null, Paper.answerOrder(s.texts, q), false, reply => tell(reply === null ? "Your model did not answer." : Paper.readAnswer(reply, s.texts, q)));
    }

    // ---- A paper of your own
    function add(url, subject, done) {
        const to = url.trim();
        if (!/^https?:\/\/\S+$/i.test(to)) {
            done("Paste the whole address, starting with https://");
            return;
        }
        const look = (address, again) => fetch(address, (text, problem, kind) => {
            const got = problem === "" ? Paper.parse(text, Logic.pageText) : null;
            const other = got && got.items.length === 0 && again && kind === "html" ? Paper.feedOf(text, address) : "";
            if (other !== "")
                look(other, false);
            else if (!got || got.items.length === 0)
                done(problem !== "" ? problem : "There is no news feed at this address");
            else if (allPapers.some(p => p.url === address))
                done("This paper is already there");
            else {
                set({ added: (mine.added ?? []).concat([{ name: got.title.replace(/,/g, "") || Web.site(address), url: address, subject: subject }]) });
                done("");
            }
        });
        look(to, true);
    }

    // ---- The web, one page at a time. scripts/page.sh stays away from this
    // computer and your own network.
    function fetch(url, done) {
        fetcher.queue = fetcher.queue.concat([{ url: url, done: done }]);
        fetcher.next();
    }
    Process {
        id: fetcher
        property var queue: []
        property var now: null
        function next() {
            if (running || now || queue.length === 0)
                return;
            now = queue[0];
            queue = queue.slice(1);
            command = ["bash", Quickshell.shellPath("scripts/page.sh"), now.url];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const one = fetcher.now;
                fetcher.now = null;
                const cut = text.indexOf("\n");
                const kind = text.slice(0, cut), page = text.slice(cut + 1);
                one?.done(kind === "error" ? "" : page, kind === "error" || cut < 1 ? page.trim() || "It did not answer" : "", kind);
                Qt.callLater(fetcher.next);
            }
        }
        onExited: Qt.callLater(fetcher.next)
    }

    // ---- The model. "t" is the paper it is for, null for a question of yours.
    function write(t, messages, story, done) {
        if (t && ticket !== t)
            return;
        // You go first.
        if (t && Ollama.busy && writer === "") {
            later.run = () => write(t, messages, story, done);
            later.restart();
            return;
        }
        if (writer === "" && (!Ollama.reachable || Ollama.own === "")) {
            done(null);
            return;
        }
        if (t && writer === "")
            wrote = Ollama.own;
        if (writer === "")
            send(t, Ollama.base + "/api/chat", "", Object.assign({ model: Ollama.own, messages: messages, stream: false, keep_alive: "5m",
                options: { num_ctx: Math.max(8192, Config.context), temperature: 0.2, num_predict: 1200 } }, story ? { format: Paper.shape } : {},
                Ollama.abilities[Ollama.own]?.includes("thinking") ? { think: false } : {}), done);
        else
            Cloud.unlock(writer, key => {
                if (key === "")
                    done(null);
                else
                    send(t, Cloud.find(writer).url + "/chat/completions", key, { model: Settings.cloudModels[writer], messages: messages, stream: false }, done);
            });
    }
    function send(t, url, key, body, done) {
        const r = new XMLHttpRequest();
        let over = false;
        const end = reply => {
            if (over)
                return;
            over = true;
            writing.stop();
            if (!t || ticket === t)
                done(reply);
        };
        writing.end = () => {
            end(null);
            r.abort();
        };
        writing.restart();
        r.onreadystatechange = () => {
            if (r.readyState !== XMLHttpRequest.DONE || over)
                return;
            let got = null;
            try {
                const all = JSON.parse(r.responseText);
                const said = all.message?.content ?? all.choices?.[0]?.message?.content ?? null;
                got = Array.isArray(said) ? said.map(p => p.type === "text" ? p.text ?? "" : "").join("") : said;
            } catch (e) {}
            end(r.status === 200 && typeof got === "string" && got !== "" ? got : null);
        };
        r.open("POST", url);
        r.setRequestHeader("Content-Type", "application/json");
        if (key !== "")
            Cloud.sign(r, writer, key, false);
        r.send(JSON.stringify(body));
    }
    Timer { id: later; property var run: () => {}; interval: 5000; onTriggered: run() }
    Timer { id: writing; property var end: () => {}; interval: 600000; onTriggered: end() }

    // One save for all that changes together. After a save the file is read back, and
    // with one for each change that brought the old stories back under a new day.
    Timer { id: save; interval: 300; onTriggered: view.writeAdapter() }
    // Such a paper is still there after an update: this has today's made again.
    function heal() {
        const real = String(stories[0]?.id ?? "").slice(0, 10);
        if (real === "" || real === file.day)
            return;
        file.used = stories.reduce((all, s) => all.concat(urls(s)), []);
        file.day = real;
    }
    Component.onCompleted: heal()
    FileView {
        id: view
        path: Quickshell.statePath("news.json")
        printErrors: false
        blockLoading: true
        onAdapterUpdated: save.restart()
        JsonAdapter {
            id: file
            property string day: ""
            property string by: ""
            property var stories: []
            property var read: ({})        // the ones you finished
            property var following: []     // [{ id, title, words, now, day }]
            property var used: []          // addresses that were in a paper already
        }
    }
}
