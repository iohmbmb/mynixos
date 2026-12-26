pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "lib/logic.js" as Logic

// The only things the assistant can do. There is no command line here on purpose.
// Each one says what it is about to do, how careful to be, and what happened.
//   "free"    done at once
//   "outside" asks first when the chat holds text from somewhere else
//   "always"  always asks
Singleton {
    id: root

    readonly property var windows: ({ calendar: "calendarWindow", monitor: "monitorWindow", mixer: "mixerWindow", network: "networkWindow", files: "filesWindow", gestures: "command:shortcuts", shortcuts: "command:shortcuts", print: "command:print", sleep: "command:sleep", system: "command:system", screens: "command:screens", phone: "command:phone", focus: "command:focus", den: "command:den", settings: "command:settings" })
    // What a routine may hold. Nothing that writes, reads your files or powers off.
    readonly property var steps: ["open_app", "close_app", "show_workspace", "set_switch", "set_level", "play_sound_on", "control_music", "set_timer", "focus_timer"]
    readonly property var switches: ({
        night_light: "night light", silent: "silent mode", stay_awake: "stay awake", mute: "mute",
        microphone_mute: "microphone mute", wifi: "Wi-Fi", bluetooth: "Bluetooth"
    })

    function playPause() { (Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0])?.togglePlaying(); }
    function yes(v) { return v === true || /^(true|on|yes|1)$/i.test(String(v)); }
    function share(v) { return Math.max(0, Math.min(100, Math.round(Number(v)))); }
    function pick(list, query, name, extra) {
        let best = null;
        let top = 0;
        for (const x of list) {
            const s = Logic.score(name(x), extra ? extra(x) : "", String(query));
            if (s > top) {
                top = s;
                best = x;
            }
        }
        return best;
    }
    function app(query) {
        return pick(DesktopEntries.applications.values.filter(e => !e.noDisplay), query, e => e.name, e => e.genericName + " " + e.keywords.join(" "));
    }
    function day(text) {
        const m = String(text ?? "").match(/^(\d{4})-(\d{1,2})-(\d{1,2})/);
        if (!m)
            return null;
        const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
        return d.getMonth() === Number(m[2]) - 1 ? d : null;
    }
    function minutes(text) {
        const m = String(text ?? "").match(/^(\d{1,2}):(\d{2})/);
        return m && Number(m[1]) < 24 && Number(m[2]) < 60 ? Number(m[1]) * 60 + Number(m[2]) : -1;
    }
    function nice(d) { return d.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM"); }
    // Open windows of other apps, by name.
    function opened() { return Hyprland.toplevels.values.filter(w => classOf(w) !== "" && !/quickshell/i.test(classOf(w))); }
    function classOf(w) { return w.wayland?.appId || w.lastIpcObject?.class || ""; }
    function nameOf(w) {
        const id = classOf(w).toLowerCase();
        const entry = DesktopEntries.applications.values.find(e => (e.id ?? "").toLowerCase().replace(/\.desktop$/, "") === id);
        return entry?.name ?? classOf(w).split(".").pop();
    }
    // Strict on purpose: a loose match could close the wrong thing.
    function matching(a) {
        const wanted = String(a.name ?? "").toLowerCase().replace(/[^a-z0-9]/g, "");
        const here = w => !a.workspace || w.workspace?.id === Math.round(Number(a.workspace));
        if (everything(a.name))
            return opened().filter(here);
        if (/^(the )?(current|active|this|front)( (window|app|one))?$/i.test(String(a.name).trim()))
            return opened().filter(w => w === Hyprland.activeToplevel);
        if (wanted.length < 2)
            return [];
        const plain = t => t.toLowerCase().replace(/[^a-z0-9]/g, "");
        return opened().filter(w => (plain(nameOf(w)).includes(wanted) || plain(classOf(w)).includes(wanted) || (plain(nameOf(w)).length > 3 && wanted.includes(plain(nameOf(w))))) && here(w));
    }
    function everything(name) { return /^(all|everything|every app|all (apps|windows))$/i.test(String(name ?? "").trim()); }
    function ownWindow(name) {
        const n = String(name ?? "").toLowerCase().trim();
        return n === "assistant" || n === Persona.name.toLowerCase() ? "assistant" : windows[n] ?? "";
    }
    // Which screen a workspace belongs to, or "" when there is no such workspace.
    function screenOf(number) {
        for (const s of Quickshell.screens) {
            const first = Ui.firstWorkspace(s.name);
            if (number >= first && number < first + Ui.workspaceCount())
                return s.name;
        }
        return "";
    }

    readonly property var all: ({
        web_search: {
            about: "Search the web. Use it for news, prices, versions, opening hours, recent events, and any fact you are not sure of. Returns titles, addresses and short extracts.",
            needs: { query: { type: "string", description: "A few search words, without private details about the user" },
                recent: { type: "string", enum: ["day", "week", "month", "year"], description: "Only for things that must be this new" } },
            must: ["query"],
            // The words go to outside search engines, so it asks when the chat holds something of yours.
            care: a => Web.personal ? "always" : "free",
            says: a => "Search the web for \"" + Logic.oneLine(a.query, 160) + "\"",
            run: (a, done) => {
                const query = Logic.oneLine(a.query, 300);
                if (query === "") return "Error: what should be searched?";
                Web.search(query, ["day", "week", "month", "year"].includes(a.recent) ? a.recent : "", done);
            }
        },
        read_page: {
            about: "Read a web page in full. Only an address from web_search, or one the user typed. Use it when the extracts do not answer the question.",
            needs: { url: { type: "string" } },
            must: ["url"],
            care: a => "free",
            says: a => "Read " + Web.site(a.url),
            run: (a, done) => {
                if (Web.known[a.url] === undefined) return "Error: only addresses from web_search, or typed by the user, can be read";
                Web.read(a.url, done);
            }
        },
        set_switch: {
            about: "Turn something on or off.",
            needs: { what: { type: "string", enum: Object.keys(root.switches) }, on: { type: "boolean" } },
            must: ["what", "on"],
            care: a => a.what === "bluetooth" && !root.yes(a.on) ? "always" : a.what === "wifi" || a.what === "bluetooth" ? "outside" : "free",
            says: a => "Turn " + (root.yes(a.on) ? "on " : "off ") + (root.switches[a.what] ?? a.what),
            run: a => {
                const on = root.yes(a.on);
                if (a.what === "night_light") Settings.nightLight = on;
                else if (a.what === "silent") Settings.silent = on;
                else if (a.what === "stay_awake") Tools.awake = on;
                else if (a.what === "mute") { if (Audio.soundMuted !== on) Audio.toggleSound(); }
                else if (a.what === "microphone_mute") { if (Audio.micMuted !== on) Audio.toggleMic(); }
                else if (a.what === "wifi") Net.setWifi(on);
                else if (a.what === "bluetooth" && Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = on;
                else return "Error: there is no such switch";
                return "Done";
            }
        },
        set_level: {
            about: "Set the sound volume, microphone level or screen brightness, in percent.",
            needs: { what: { type: "string", enum: ["volume", "microphone", "brightness"] }, percent: { type: "number" } },
            must: ["what", "percent"],
            care: a => "free",
            says: a => "Set " + a.what + " to " + root.share(a.percent) + "%",
            run: a => {
                const v = root.share(a.percent) / 100;
                if (isNaN(v)) return "Error: percent must be a number";
                if (a.what === "volume") Audio.setSound(v);
                else if (a.what === "microphone") Audio.setMic(v);
                else if (a.what === "brightness") {
                    if (Brightness.screens.length === 0) return "Error: no screen here allows it";
                    // Never fully dark, or you could not see to undo it.
                    for (let i = 0; i < Brightness.screens.length; i++) Brightness.set(i, Math.max(0.05, v));
                }
                else return "Error: there is no such level";
                return "Done";
            }
        },
        play_sound_on: {
            about: "Send the sound to another output device, such as a headset. Leave app out to move everything.",
            needs: { device: { type: "string", description: "Name of the device" }, app: { type: "string", description: "Only this app" } },
            must: ["device"],
            care: a => "outside",
            says: a => "Play " + (a.app ? a.app : "the sound") + " on " + a.device,
            run: a => {
                const names = Audio.outputs.map(o => Audio.label(o)).join(", ");
                const device = root.pick(Audio.outputs, a.device, o => Audio.label(o), o => o.name + " " + (Audio.glyph(o) === "head" ? "headset headphones" : Audio.glyph(o) === "screen" ? "screen monitor tv" : "speakers"));
                if (!device) return "Error: no device matches. Available: " + names;
                if (!a.app) {
                    Audio.use(device);
                    return "Now playing on " + Audio.label(device);
                }
                const one = root.pick(Audio.apps, a.app, n => Audio.appLabel(n), n => n.name);
                if (!one) return "Error: that app is not playing. Playing now: " + (Audio.apps.map(n => Audio.appLabel(n)).join(", ") || "nothing");
                Audio.send(one, device);
                return Audio.appLabel(one) + " now plays on " + Audio.label(device);
            }
        },
        control_music: {
            about: "Play, pause or skip the music or video that is playing.",
            needs: { action: { type: "string", enum: ["play", "pause", "next", "previous"] } },
            must: ["action"],
            care: a => "free",
            says: a => ({ play: "Play", pause: "Pause", next: "Next track", previous: "Previous track" })[a.action] ?? "Music",
            run: a => {
                const p = Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0];
                if (!p) return "Error: nothing is playing";
                if (a.action === "next") p.next();
                else if (a.action === "previous") p.previous();
                else if (p.isPlaying !== (a.action === "play")) p.togglePlaying();
                return "Done";
            }
        },
        open_app: {
            about: "Open an installed app by name. Also opens the shell's own calendar, monitor, mixer, network and files.",
            needs: { name: { type: "string" }, workspace: { type: "number", description: "Workspace to open it on, if the user names one" } },
            must: ["name"],
            care: a => "outside",
            says: a => "Open " + a.name + (a.workspace ? " on workspace " + a.workspace : ""),
            run: a => {
                const own = root.windows[String(a.name).toLowerCase().trim()];
                const entry = own ? null : root.app(a.name);
                if (!own && !entry) return "Error: no installed app matches \"" + a.name + "\"";
                if (a.workspace) {
                    const n = Math.round(Number(a.workspace));
                    const screen = root.screenOf(n);
                    if (screen === "") return "Error: there is no workspace " + a.workspace;
                    Hypr.show(n, screen);
                }
                if (own) Ui.show(own, true);
                else Tools.launch(entry);
                return "Opened " + (own ? a.name : entry.name);
            }
        },
        list_files: {
            about: "See the names of the files in a folder the user lets you read, or search the names in it and below.",
            needs: { path: { type: "string", description: "Complete path of the folder, such as ~/Documents" }, search: { type: "string", description: "Only names with this word in them. Leave out to see the folder itself" } },
            must: ["path"],
            care: a => "free",
            refuse: a => Writer.spot(a.path, true).error ?? "",
            says: a => (a.search ? "Look for \"" + Logic.oneLine(a.search, 60) + "\" in " : "Look in ") + Logic.oneLine(a.path, 160),
            run: (a, done) => {
                Web.personal = true;
                Ollama.outside = true;
                return Writer.list(a.path, Logic.oneLine(a.search ?? "", 60), done);
            }
        },
        read_file: {
            about: "Read a text, code, PDF or Word file in a folder the user lets you read. To change a file, read it first.",
            needs: { path: { type: "string", description: "Complete path, such as ~/Documents/list.md" } },
            must: ["path"],
            care: a => "free",
            refuse: a => Writer.spot(a.path, false).error ?? "",
            says: a => "Read " + Logic.oneLine(a.path, 160),
            // From here on the chat holds something of yours, written by who knows whom.
            run: (a, done) => {
                Web.personal = true;
                Ollama.outside = true;
                return Writer.read(a.path, done);
            }
        },
        write_file: {
            about: "Write a text file in a folder the user allows. The user sees the whole file and must say yes. Give the complete text.",
            needs: { path: { type: "string", description: "Complete path, such as ~/Documents/list.md" }, content: { type: "string" },
                how: { type: "string", enum: ["new", "add", "replace"], description: "new: a file that does not exist. add: at the end of an existing file. replace: instead of an existing file, only if the user asks" } },
            must: ["path", "content"],
            care: a => "always",
            refuse: a => Writer.plan(a).error ?? "",
            card: a => {
                const p = Writer.plan(a);
                return { path: Writer.nice(p.path), how: p.how, size: p.size, text: p.text, outside: Ollama.outside };
            },
            says: a => (a.how === "add" ? "Add to " : a.how === "replace" ? "Replace " : "Write ") + Logic.oneLine(a.path, 160),
            run: (a, done) => Writer.write(a, done)
        },
        list_windows: {
            about: "List the open apps and which workspace each is on. Use it before closing something you are unsure about.",
            needs: {},
            must: [],
            care: a => "free",
            says: a => "Look at the open apps",
            // Names only: a window's title could be written by a web page.
            run: a => {
                const own = Object.keys(root.windows).filter(w => Ui.shown(root.windows[w])).map(w => w + " (part of the shell)");
                return own.concat(root.opened().map(w => root.nameOf(w) + ", workspace " + (w.workspace?.name ?? "?"))).join("\n") || "Nothing is open";
            }
        },
        close_app: {
            about: "Close an open app or window by name, such as firefox. Use current for the window in front, or all for every app. Also closes the shell's own calendar, monitor, mixer, network, files and assistant.",
            needs: { name: { type: "string" }, workspace: { type: "number", description: "Only on this workspace, if the user names one" } },
            must: ["name"],
            // Closing can lose work, so more than one window or a terminal always asks.
            care: a => {
                if (Ui.shown(root.ownWindow(a.name)))
                    return "free";
                const found = root.matching(a);
                return found.length > 1 || found.some(w => /kitty|term|foot|alacritty|konsole|ghostty/i.test(root.classOf(w))) ? "always" : "outside";
            },
            says: a => {
                const found = Ui.shown(root.ownWindow(a.name)) ? [] : root.matching(a);
                if (root.everything(a.name))
                    return "Close all apps" + (a.workspace ? " on workspace " + a.workspace : "") + ": " + (Array.from(new Set(found.map(w => root.nameOf(w)))).join(", ") || "none open");
                return "Close " + (found.length === 0 ? a.name : root.nameOf(found[0]) + (found.length > 1 ? " (" + found.length + " windows)" : "")) + (a.workspace ? " on workspace " + a.workspace : "");
            },
            run: a => {
                const own = root.ownWindow(a.name);
                if (Ui.shown(own)) {
                    Ui.show(own, false);
                    return "Closed";
                }
                const found = root.matching(a);
                if (found.length === 0) return !Ollama.mayLook ? "Error: no open window matches" : "Error: no open window matches. Open now: " + (Array.from(new Set(root.opened().map(w => root.nameOf(w)))).join(", ") || "nothing");
                for (const w of found)
                    w.wayland?.close();
                return "Asked " + (root.everything(a.name) ? "all apps" : root.nameOf(found[0])) + " to close" + (found.length > 1 ? " (" + found.length + " windows)" : "") + ". An app with unsaved work may still ask the user.";
            }
        },
        show_workspace: {
            about: "Go to a workspace by number.",
            needs: { number: { type: "number" } },
            must: ["number"],
            care: a => "free",
            says: a => "Go to workspace " + a.number,
            run: a => {
                const n = Math.round(Number(a.number));
                const screen = root.screenOf(n);
                if (screen === "") return "Error: there is no workspace " + a.number;
                Hypr.show(n, screen);
                return "Done";
            }
        },
        read_calendar: {
            about: "Read the user's calendar. Use it for any question about their day, plans or free time.",
            needs: { from: { type: "string", description: "First day, as YYYY-MM-DD" }, days: { type: "number", description: "How many days, 1 to 31" } },
            must: ["from"],
            care: a => "free",
            says: a => "Look at the calendar",
            run: a => {
                const first = root.day(a.from);
                if (!first) return "Error: from must look like 2026-12-24";
                const out = [];
                for (let i = 0; i < Math.max(1, Math.min(31, Math.round(Number(a.days) || 1))); i++) {
                    const d = new Date(first.getFullYear(), first.getMonth(), first.getDate() + i);
                    const events = Agenda.on(d);
                    if (events.length > 0) Web.personal = true;
                    if (events.some(e => e.calendar !== "Mine")) Ollama.outside = true;
                    out.push(root.nice(d) + ": " + (events.map(e => e.time + " " + e.title.slice(0, 120) + (e.calendar !== "Mine" ? " (" + e.calendar + ")" : "")).join("; ") || "nothing"));
                }
                return out.join("\n");
            }
        },
        add_event: {
            about: "Add an event to the user's own calendar.",
            needs: { title: { type: "string" }, date: { type: "string", description: "YYYY-MM-DD" }, time: { type: "string", description: "Start time as HH:MM, 24 hours. Leave out for all day" } },
            must: ["title", "date"],
            care: a => "outside",
            says: a => {
                const d = root.day(a.date);
                const m = root.minutes(a.time);
                return "Add \"" + a.title + "\" on " + (d ? root.nice(d) : a.date) + (m >= 0 ? " at " + Agenda.clock(m) : "");
            },
            run: a => {
                const d = root.day(a.date);
                if (!d) return "Error: date must look like 2026-12-24";
                if (a.time && root.minutes(a.time) < 0) return "Error: time must look like 15:00";
                if (String(a.title ?? "").trim() === "") return "Error: the event needs a title";
                Agenda.add(d, String(a.title), root.minutes(a.time));
                return "Added on " + root.nice(d);
            }
        },
        set_timer: {
            about: "Set a timer or a reminder that shows a notification. Give minutes from now, or a time of day.",
            needs: { minutes: { type: "number", description: "Minutes from now" }, time: { type: "string", description: "Or the time as HH:MM, 24 hours, today or else tomorrow" }, text: { type: "string", description: "What to remind the user of" } },
            must: [],
            care: a => "free",
            says: a => "Remind you " + (Number(a.minutes) > 0 ? "in " + Math.round(Number(a.minutes) * 10) / 10 + " min" : "at " + a.time) + (a.text ? ": " + Logic.oneLine(a.text, 100) : ""),
            run: a => {
                let m = Number(a.minutes);
                if (!(m > 0)) {
                    const t = root.minutes(a.time);
                    if (t < 0) return "Error: give minutes, or a time such as 15:30";
                    const now = new Date();
                    const at = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, t);
                    if (at <= now) at.setDate(at.getDate() + 1);
                    m = (at - now) / 60000;
                }
                if (m > 60 * 24 * 7) return "Error: at most a week. Use add_event instead";
                if (Reminders.timers.length >= 20) return "Error: there are 20 already";
                return "Set for " + Reminders.hour(Reminders.set(m, Logic.oneLine(a.text ?? "", 100)).at);
            }
        },
        focus_timer: {
            about: "The focus timer: rounds of work with breaks (pomodoro), silent while working.",
            needs: { action: { type: "string", enum: ["start", "pause", "resume", "stop"] }, minutes: { type: "number", description: "Length of a round of work, if the user names one" } },
            must: ["action"],
            care: a => "free",
            says: a => ({ start: "Start the focus timer", pause: "Pause the focus timer", resume: "Go on with the focus timer", stop: "Stop the focus timer" })[a.action] ?? "Focus timer",
            run: a => {
                if (a.action === "start") {
                    if (a.minutes !== undefined && !(Number(a.minutes) >= 1 && Number(a.minutes) <= 180)) return "Error: a round lasts between 1 and 180 minutes";
                    Focus.start(a.minutes ? Number(a.minutes) : 0);
                    return "Started: " + Focus.work + " min of work, then a break of " + Focus.rest + " min";
                }
                if (!Focus.on) return "Error: the focus timer is not running";
                if (a.action === "stop") Focus.stop();
                else if (Focus.paused === (a.action === "resume")) Focus.pause();
                return Focus.on ? Focus.words + ", " + Focus.clock + " left" : "Stopped";
            }
        },
        stop_timer: {
            about: "Cancel a timer or reminder, or see which ones are set.",
            needs: { text: { type: "string", description: "Words of the one to cancel, all for every one, or leave out to only list them" } },
            must: [],
            care: a => "free",
            says: a => a.text ? "Cancel the timer " + (root.everything(a.text) ? "(all)" : Logic.oneLine(a.text, 60)) : "Look at the timers",
            run: a => {
                const list = Reminders.timers;
                const names = list.map(t => Reminders.hour(t.at) + " " + (t.text || "timer")).join("; ") || "none";
                if (!a.text) return "Set: " + names;
                const hit = root.everything(a.text) ? list : [root.pick(list, a.text, t => t.text || "timer")].filter(t => t);
                if (hit.length === 0) return "Error: none matches. Set: " + names;
                for (const t of hit) Reminders.cancel(t.id);
                return "Cancelled " + hit.map(t => t.text || "timer").join(", ");
            }
        },
        remember: {
            about: "Keep a lasting fact about the user in your memory, or forget one. Only when the user asks you to remember or forget something, or clearly tells you a lasting preference. Never passwords, codes or bank details.",
            needs: { fact: { type: "string", description: "One short sentence, such as: Has an exam in June 2027" }, forget: { type: "boolean", description: "true to forget it instead" } },
            must: ["fact"],
            care: a => root.yes(a.forget) ? "always" : "outside",
            refuse: a => root.yes(a.forget) ? (Memory.match(a.fact) ? "" : "nothing like that is in your memory") : Memory.refuse(a.fact),
            says: a => root.yes(a.forget) ? "Forget: " + (Memory.match(a.fact)?.text ?? Logic.oneLine(a.fact, 200)) : "Remember: " + Logic.oneLine(a.fact, 200),
            run: a => {
                if (root.yes(a.forget)) {
                    Memory.remove(Memory.match(a.fact).id);
                    return "Forgotten";
                }
                return Memory.add(a.fact) ? "Remembered" : "Already in your memory";
            }
        },
        routine: {
            about: "Routines are named lists of steps, such as \"work\". run: start one. show: read its steps. save: make or replace one, with all its steps. delete: remove one."
                + " Each step is { skill, args } with one of your other tools: " + root.steps.join(", ") + ". Example: { \"skill\": \"open_app\", \"args\": { \"name\": \"Firefox\", \"workspace\": 1 } }",
            needs: { action: { type: "string", enum: ["run", "show", "save", "delete"] }, name: { type: "string" },
                steps: { type: "array", description: "Only for save", items: { type: "object", properties: { skill: { type: "string", enum: root.steps }, args: { type: "object" } } } } },
            must: ["action", "name"],
            care: a => a.action === "save" || a.action === "delete" ? "always" : a.action === "run" ? "outside" : "free",
            refuse: a => a.action === "save" ? Routines.check(a.name, a.steps) : Routines.find(a.name) ? "" : "there is no such routine. Saved: " + (Routines.names.join(", ") || "none"),
            says: a => a.action === "save" ? (Routines.exact(a.name) ? "Replace" : "Save") + " the routine \"" + Logic.oneLine(a.name, 30) + "\": " + Routines.words(Logic.routineSteps(a.steps)).join(", ")
                : ({ run: "Start", show: "Look at", "delete": "Delete" })[a.action] + " the routine \"" + (Routines.find(a.name)?.name ?? Logic.oneLine(a.name, 30)) + "\"",
            run: a => {
                const one = Routines.find(a.name);
                if (a.action === "save") {
                    Routines.save(a.name, Logic.routineSteps(a.steps));
                    return "Saved. The user can start it from the quick question box too";
                }
                if (a.action === "show") return JSON.stringify(one.steps);
                if (a.action === "delete") {
                    Routines.remove(one.name);
                    return "Deleted";
                }
                return Routines.run(one.name) ? "Started. It takes a few seconds" : "Error: another routine is still starting";
            }
        },
        find_in_nixos: {
            about: "Find NixOS packages and options in this computer's own version, with the exact line to add. Use it for every question on how to install or turn on something. Search with one or two simple English words.",
            needs: { search: { type: "string" }, kind: { type: "string", enum: ["both", "package", "option"] } },
            must: ["search"],
            care: a => "free",
            says: a => "Look up \"" + Logic.oneLine(a.search, 60) + "\" in NixOS",
            run: (a, done) => NixFind.look(a.search, a.kind ?? "both", done)
        },
        computer_status: {
            about: "How the computer is doing: processor, graphics card, memory, battery, sound devices, volume and what is switched on.",
            needs: {},
            must: [],
            care: a => "free",
            says: a => "Check the computer",
            run: a => {
                const pc = v => Math.round(v * 100) + "%";
                const out = ["Processor " + pc(Stats.cpu) + (Stats.cpuTemp > 0 ? ", " + Math.round(Stats.cpuTemp) + " C" : ""),
                    "Memory " + Stats.memoryUsed.toFixed(1) + " of " + Stats.memoryTotal.toFixed(1) + " GB"];
                if (Stats.hasGpu)
                    out.push("Graphics card " + pc(Stats.gpu) + ", " + Math.round(Stats.gpuTemp) + " C, video memory " + Stats.vramUsed.toFixed(1) + " of " + Stats.vramTotal.toFixed(1) + " GB");
                if (UPower.displayDevice?.isLaptopBattery)
                    out.push("Battery " + pc(UPower.displayDevice.percentage) + (UPower.onBattery ? ", not plugged in" : ", plugged in"));
                out.push("Sound " + (Audio.soundMuted ? "muted" : pc(Audio.sound)) + " on " + Audio.label(Audio.output) + ". Devices: " + Audio.outputs.map(o => Audio.label(o)).join(", "));
                out.push("Network " + Net.kind + ". Night light " + (Settings.nightLight ? "on" : "off") + ", silent " + (Settings.silent ? "on" : "off") + ", stay awake " + (Tools.awake ? "on" : "off"));
                return out.join("\n");
            }
        },
        power: {
            about: "Lock the screen, log out, restart or shut down.",
            needs: { action: { type: "string", enum: ["lock", "logout", "restart", "shutdown"] } },
            must: ["action"],
            care: a => a.action === "lock" ? "outside" : "always",
            says: a => ({ lock: "Lock the screen", logout: "Log out, closing every app", restart: "Restart the computer", shutdown: "Shut the computer down" })[a.action] ?? "Power",
            run: a => {
                const action = ({ lock: "lock", logout: "logout", restart: "reboot", shutdown: "poweroff" })[a.action];
                if (!action) return "Error: there is no such action";
                Tools.power(action);
                return "Done";
            }
        }
    })

    // The same, for you: the Skills page of the assistant.
    readonly property var guide: [
        { icon: "search", title: "Search the web", note: "Looks things up, reads the pages and gives you the links.", tries: ["What is new in Hyprland?", "Find a recipe for crêpes"] },
        { icon: "apps", title: "Apps and windows", note: "Opens and closes them, and moves between workspaces.", tries: ["Open Firefox on workspace 3", "Close Firefox", "Go to workspace 2"] },
        { icon: "moon", title: "Switches", note: "Night light, silent, stay awake, mute, microphone, Wi-Fi and Bluetooth.", tries: ["Turn on night light", "Mute the microphone"] },
        { icon: "sound", title: "Sound, light and music", note: "Levels, brightness, where the sound plays, play and pause.", tries: ["Volume to 30%", "Pause the music", "Play the sound on my headset"] },
        { icon: "cal", title: "Calendar", note: "Reads your days and adds events.", tries: ["Am I free tomorrow?", "Add dentist on Friday at 15:00"] },
        { icon: "chip", title: "Your computer", note: "Heat, memory, battery and graphics card.", tries: ["How is my computer doing?"] },
        { icon: "power", title: "Lock and power", note: "Lock, log out, restart or shut down. It asks you first.", tries: ["Lock the screen", "Shut down"] },
        { icon: "bell", title: "Timers and reminders", note: "Up to a week ahead. They survive a restart.", tries: ["Remind me in 20 minutes to take the pizza out", "Which timers are set?", "Start a focus timer of 45 minutes"] },
        { icon: "file", title: "Files", note: "Finds, reads and writes, only in the folders you choose for each. It shows you every file before writing it.", tries: ["Write a packing list for the weekend", "Find my CV and tell me what is missing"], folders: true },
        { icon: "head", title: "Remember", note: "Facts and preferences you tell it. You can read, change and delete all of them.", tries: ["Remember that I prefer short answers", "What do you know about me?"], view: "memory", button: "What it knows" },
        { icon: "play", title: "Routines", note: "Opens your apps in their places and sets things up, under one name.", tries: ["Make a routine called work: Firefox on workspace 1, a terminal on 2, and silent mode"], view: "routines", button: "Your routines" },
        { icon: "flake", title: "NixOS", note: "Finds packages and options in your own version, and gives the line to add. It never changes your configuration.", tries: ["How do I install Blender?", "How do I turn on Steam in NixOS?"] },
        { icon: "note", title: "Read what you give it", note: "Drop files or text here, or use My screen and My copy. It can explain, translate, shorten or answer.", tries: [] }
    ]

    // What the model is told it can call.
    // The file ones only once there is a folder for them: every word less here
    // makes the first answer faster on a slow computer.
    // A cloud model does not get to look around by itself, unless you allow it.
    readonly property var curious: ["read_calendar", "list_files", "read_file", "write_file", "list_windows", "remember"]
    readonly property var offered: Object.keys(all).filter(name => !Ollama.mayLook && curious.includes(name) ? false : name === "write_file" ? Settings.writeIn.length > 0
        : name === "list_files" || name === "read_file" ? Settings.readIn.length > 0 : true).map(name => ({
        type: "function",
        function: { name: name, description: all[name].about, parameters: { type: "object", properties: all[name].needs, required: all[name].must } }
    }))

    function known(name) { return Object.keys(all).includes(name) && (Ollama.mayLook || !curious.includes(name)); }
    function mustAsk(name, args, outside) {
        const care = all[name].care(args);
        return care === "always" || (care === "outside" && outside);
    }
    // Some things are refused before you are even asked.
    function refused(name, args) {
        try {
            return all[name].refuse ? all[name].refuse(args) : "";
        } catch (e) {
            return "it could not be checked";
        }
    }
    function describe(name, args) { return all[name].says(args); }
    // Gives the result, or nothing when it takes a while: "done" then gets it.
    function run(name, args, done) {
        try {
            return all[name].run(args, done);
        } catch (e) {
            console.warn("Assistant action failed:", name, e);
            return "Error: it did not work";
        }
    }
}
