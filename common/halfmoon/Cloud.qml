pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Models that run at a company instead of on your computer. Off until you add
// a key and pick one. Your words then go there, so the panel always says so.
Singleton {
    id: root

    readonly property var services: [
        { id: "mistral", name: "Mistral", url: "https://api.mistral.ai/v1", page: "https://console.mistral.ai/api-keys" },
        { id: "anthropic", name: "Claude", url: "https://api.anthropic.com/v1", page: "https://platform.claude.com/settings/keys" },
        { id: "openai", name: "OpenAI", url: "https://api.openai.com/v1", page: "https://platform.openai.com/api-keys" },
        { id: "google", name: "Gemini", url: "https://generativelanguage.googleapis.com/v1beta/openai", page: "https://aistudio.google.com/apikey" },
        { id: "openrouter", name: "OpenRouter", url: "https://openrouter.ai/api/v1", page: "https://openrouter.ai/settings/keys" },
        { id: "ollama", name: "Ollama Cloud", url: "https://ollama.com/v1", page: "https://ollama.com/settings/keys" },
        { id: "other", name: "Other", url: Settings.cloudUrl, page: "" }
    ]
    function find(id) { return services.find(s => s.id === id) ?? null; }

    // The one in use. Empty: your own computer.
    readonly property string service: Settings.cloud
    readonly property string model: Settings.cloudModels[service] ?? ""
    readonly property bool on: service !== "" && model !== "" && find(service) !== null
    readonly property string name: find(service)?.name ?? ""
    readonly property string url: find(service)?.url ?? ""
    // What it can do, when the service tells. Otherwise null.
    readonly property var can: (lists[service] ?? []).find(m => m.name === model)?.can ?? Settings.cloudCan[service + " " + model] ?? null

    property var keys: ({})           // service -> key, never written to the settings
    property var saved: []            // services that have one
    property var lists: ({})          // service -> [{ name, can }]
    property string problem: ""
    property string looking: ""

    function use(id, model) {
        const can = (lists[id] ?? []).find(m => m.name === model)?.can ?? null;
        Settings.cloudModels = Object.assign({}, Settings.cloudModels, { [id]: model });
        Settings.cloudCan = can ? { [id + " " + model]: can } : {};
        Settings.cloud = id;
    }

    // Keeps the key in its own file, then asks the service for its models.
    function save(id, key) {
        const clean = key.replace(/\s+/g, "");
        if (clean === "" || saver.running)
            return;
        problem = "";
        saver.service = id;
        saver.key = clean;
        saver.command = ["sh", Quickshell.shellPath("scripts/keys.sh"), "save", id];
        saver.running = true;
    }
    function forget(id) {
        Quickshell.execDetached(["sh", Quickshell.shellPath("scripts/keys.sh"), "forget", id]);
        keys = Object.assign({}, keys, { [id]: "" });
        lists = Object.assign({}, lists, { [id]: undefined });
        saved = saved.filter(s => s !== id);
        problem = "";
        if (Settings.cloud === id)
            Ollama.toPlace("", "");
    }
    // Reads the key when it is needed, then calls done(key).
    property var waiting: []
    function unlock(id, done) {
        if (keys[id]) {
            done(keys[id]);
            return;
        }
        waiting = waiting.concat([{ id: id, done: done }]);
        readNext();
    }
    function readNext() {
        if (reader.running || waiting.length === 0)
            return;
        reader.command = ["sh", Quickshell.shellPath("scripts/keys.sh"), "read", waiting[0].id];
        reader.running = true;
    }
    function look(id) {
        problem = "";
        const s = find(id);
        if (!s || s.url === "")
            return;
        looking = id;
        unlock(id, key => {
            if (key === "") {
                looking = "";
                return;
            }
            const r = new XMLHttpRequest();
            r.onreadystatechange = () => {
                if (r.readyState !== XMLHttpRequest.DONE)
                    return;
                if (looking === id)
                    looking = "";
                const list = r.status === 200 ? Logic.cloudModels(r.responseText, id) : null;
                if (list)
                    lists = Object.assign({}, lists, { [id]: list });
                else
                    problem = Logic.cloudTrouble(r.status, r.responseText, s.name, key).replace(/\s+/g, " ");
            };
            r.open("GET", s.url + "/models" + (id === "anthropic" ? "?limit=100" : ""));
            sign(r, id, key, true);
            r.send();
        });
    }
    function sign(r, id, key, listing) {
        if (id === "anthropic" && listing) {
            r.setRequestHeader("x-api-key", key);
            r.setRequestHeader("anthropic-version", "2023-06-01");
        } else {
            r.setRequestHeader("Authorization", "Bearer " + key);
        }
    }
    // What is sent with a question.
    function compose(messages, tools, mayAct) {
        const body = { model: model, messages: Logic.cloudMessages(messages, service), stream: true };
        if (["openai", "google", "openrouter", "anthropic"].includes(service))
            body.stream_options = { include_usage: true };
        // A chat with actions in it still needs their list, even when none may be used.
        if (mayAct || body.messages.some(m => m.tool_calls)) {
            body.tools = tools;
            body.tool_choice = mayAct ? "auto" : "none";
        }
        return body;
    }

    Process {
        running: true
        command: ["sh", Quickshell.shellPath("scripts/keys.sh"), "list"]
        stdout: StdioCollector { onStreamFinished: root.saved = text.trim().split("\n").filter(s => s !== "") }
    }
    Process {
        id: saver
        property string service: ""
        property string key: ""
        stdinEnabled: true
        // Through the input, so no other program sees it.
        onStarted: saver.write(saver.key + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                const id = saver.service;
                if (text.trim() !== "ok") {
                    root.problem = "The key could not be saved";
                } else {
                    root.keys = Object.assign({}, root.keys, { [id]: saver.key });
                    root.saved = root.saved.filter(s => s !== id).concat([id]);
                    root.look(id);
                }
                saver.key = "";
            }
        }
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                const first = root.waiting[0];
                if (!first)
                    return;
                const key = text.trim();
                root.waiting = root.waiting.slice(1);
                if (key !== "")
                    root.keys = Object.assign({}, root.keys, { [first.id]: key });
                first.done(key);
            }
        }
        onExited: Qt.callLater(root.readNext)
    }
}
