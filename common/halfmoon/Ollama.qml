pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool reachable: false
    property var installed: []        // [{ name, gb }]
    readonly property var models: installed.map(m => m.name)
    property var inMemory: []         // names of the loaded ones
    property var loaded: null         // { name, gb, until }
    property bool busy: false
    // The one you picked, as long as it is still installed.
    readonly property string model: models.includes(Settings.model) ? Settings.model : Config.model !== "" ? Config.model : loaded?.name ?? models[0] ?? ""
    readonly property string status: !reachable ? "Ollama is not running" : loaded ? loaded.name + " is loaded" : model !== "" ? model + ", ready" : "No model installed"

    ListModel { id: chat }
    readonly property ListModel messages: chat
    property var request: null
    property bool unread: false       // answered while the panel was closed

    function call(method, path, body, done) {
        const r = new XMLHttpRequest();
        r.onreadystatechange = () => {
            if (r.readyState === XMLHttpRequest.DONE)
                done(r.status === 200 ? r.responseText : null);
        };
        r.open(method, Config.ollamaUrl + path);
        if (body)
            r.setRequestHeader("Content-Type", "application/json");
        r.send(body ? JSON.stringify(body) : undefined);
    }
    function refresh() {
        call("GET", "/api/ps", null, text => {
            reachable = text !== null;
            const running = text ? JSON.parse(text).models ?? [] : [];
            inMemory = running.map(m => m.name);
            const m = running.find(m => m.name === model) ?? running[0] ?? null;
            loaded = m ? { name: m.name, gb: (m.size_vram || m.size) / 1e9, until: Date.parse(m.expires_at) } : null;
        });
        if (installed.length === 0)
            find();
    }
    // Every model on this computer that can chat. Embedding models cannot, and
    // Ollama's cloud models would send your words elsewhere.
    function find() {
        call("GET", "/api/tags", null, text => {
            if (text !== null)
                installed = sort(JSON.parse(text).models ?? []);
        });
    }
    function sort(list) {
        return list.filter(m => !m.remote_host && !m.remote_model && !/embed|minilm|(^|\/)bge-/i.test(m.name) && !/bert/i.test(m.details?.family ?? ""))
            .map(m => ({ name: m.name, gb: m.size / 1e9 })).sort((a, b) => a.name.localeCompare(b.name));
    }
    function choose(name) {
        Settings.model = name;
        refresh();
    }
    function unload() {
        if (loaded)
            call("POST", "/api/generate", { model: loaded.name, keep_alive: 0 }, () => refresh());
    }
    function load() {
        if (model !== "")
            call("POST", "/api/generate", { model: model }, () => refresh());
    }

    function clear() {
        stop();
        chat.clear();
    }
    function stop() {
        const r = request;
        request = null;
        busy = false;
        if (r)
            r.abort();
    }
    function ask(question) {
        if (busy || question.trim() === "")
            return;
        chat.append({ mine: true, body: question.trim() });
        const history = [];
        for (let i = 0; i < chat.count; i++)
            history.push({ role: chat.get(i).mine ? "user" : "assistant", content: chat.get(i).body });
        chat.append({ mine: false, body: "" });
        const at = chat.count - 1;
        busy = true;

        const r = new XMLHttpRequest();
        request = r;
        let used = 0;
        let answer = "";
        r.onreadystatechange = () => {
            if (request !== r)
                return;
            if (r.readyState === XMLHttpRequest.LOADING || r.readyState === XMLHttpRequest.DONE) {
                // One JSON object per line. Keep a half-received line for later.
                const text = r.responseText;
                const end = r.readyState === XMLHttpRequest.DONE ? text.length : text.lastIndexOf("\n") + 1;
                for (const line of text.slice(used, end).split("\n")) {
                    if (line.trim() === "")
                        continue;
                    try { answer += JSON.parse(line).message?.content ?? ""; } catch (e) {}
                }
                used = Math.max(used, end);
                if (answer !== "")
                    chat.setProperty(at, "body", answer.replace(/<think>[\s\S]*?(<\/think>|$)/g, "").trim());
            }
            if (r.readyState === XMLHttpRequest.DONE) {
                if (r.status !== 200)
                    chat.setProperty(at, "body", "I could not reach Ollama at " + Config.ollamaUrl + ". Check that it is running and that a model is installed.");
                request = null;
                busy = false;
                refresh();
                answered(chat.get(at).body);
            }
        };
        r.open("POST", Config.ollamaUrl + "/api/chat");
        r.setRequestHeader("Content-Type", "application/json");
        r.send(JSON.stringify({ model: model, messages: history, stream: true }));
    }

    // With the panel open you are already looking at the answer.
    function answered(text) {
        if (Ui.assistant)
            return;
        unread = true;
        Notifs.say("spark", "Your assistant answered", text.replace(/[*`#]/g, "").slice(0, 200), () => {
            if (!Ui.assistant)
                Ui.toggleAssistant(Ui.focusedScreen());
        });
    }
    Connections {
        target: Ui
        function onAssistantChanged() { if (Ui.assistant) root.unread = false; }
    }

    // Puts the clipboard after a short request, only when you press the button.
    function askAboutCopy(prompt) {
        clipboard.prompt = prompt;
        clipboard.running = true;
    }
    Process {
        id: clipboard
        property string prompt: ""
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: if (text !== "") root.ask(clipboard.prompt + "\n\n" + text.slice(0, 8000))
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
