import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Talks to greetd: who logs in, with what password, into which session.
Scope {
    id: root

    // Written by greeter.nix: { users: [{ name, title }], videos, sessions, session, keyboard, preview }
    readonly property var info: JSON.parse(Quickshell.env("HALFMOON_GREETER") || "{}")
    readonly property bool preview: info.preview === true

    property string typed: ""
    property bool busy: false
    property bool wrong: false
    property bool opening: false
    property string message: ""
    property string hint: "Password"
    // Shows what you typed. It never outlives the password it was turned on for.
    property bool peek: false
    onTypedChanged: if (typed === "") peek = false
    onBusyChanged: if (busy) peek = false
    property bool answered: false     // the password has been sent
    property bool waiting: false      // greetd asked for something more, such as a code

    // The small controls at the bottom appear when you move the mouse.
    property bool awake: false

    readonly property var users: info.users ?? []
    readonly property var user: users.find(u => u.name === Settings.greeterUser) ?? users[0] ?? { name: "", title: "" }
    property var sessions: []         // { id, name, command }
    readonly property var session: sessions.find(s => s.id === Settings.greeterSession)
        ?? sessions.find(s => s.id === info.session) ?? sessions[0] ?? { id: "", name: "Hyprland", command: "Hyprland" }

    property var videos: []
    property int at: 0
    property int broken: 0
    readonly property string video: broken < videos.length ? videos[at] ?? "" : ""

    property bool searched: false
    readonly property string videoProblem: (info.videos ?? "") === "" ? "No video folder is set"
        : searched && videos.length === 0 ? "No videos found in " + info.videos
        : searched && video === "" ? "None of the videos could be played" : ""

    function wake() {
        awake = true;
        rest.restart();
    }
    function edit(text) {
        wake();
        if (busy || opening)
            return;
        typed = text;
        wrong = false;
        message = "";
    }
    function submit() {
        wake();
        if (busy || opening || typed === "")
            return;
        busy = true;
        if (preview) {
            pretend.start();
        } else if (!Greetd.available) {
            fail("The login service is not answering");
        } else if (waiting) {
            waiting = false;
            Greetd.respond(typed);
        } else {
            startOver();
            Greetd.createSession(user.name);
        }
    }
    function startOver() {
        answered = false;
        waiting = false;
        hint = "Password";
        if (!preview && Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
    }
    function fail(why) {
        busy = false;
        waiting = false;
        answered = false;
        typed = "";
        hint = "Password";
        message = why;
        wrong = true;
        wake();
    }
    function open() {
        busy = false;
        typed = "";
        opening = true;
        leave.start();
    }
    function chooseUser(name) {
        if (busy || opening)
            return;
        startOver();
        edit("");
        Settings.greeterUser = name;
    }
    function nextUser() {
        wake();
        if (users.length > 1)
            chooseUser(users[(users.findIndex(u => u.name === user.name) + 1) % users.length].name);
    }
    function nextSession() {
        wake();
        const i = sessions.findIndex(s => s.id === session.id);
        Settings.greeterSession = sessions[(i + 1) % sessions.length].id;
    }
    function nextVideo() {
        wake();
        if (videos.length > 1)
            at = (at + 1) % videos.length;
    }
    function skipBroken() {
        broken++;
        at = (at + 1) % Math.max(1, videos.length);
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired && !root.answered) {
                root.answered = true;
                Greetd.respond(root.typed);
            } else if (responseRequired) {
                root.busy = false;
                root.typed = "";
                root.waiting = true;
                root.hint = message.replace(/:\s*$/, "");
            } else {
                root.message = message;
            }
        }
        function onAuthFailure(message) { root.fail("Wrong password, try again"); }
        function onReadyToLaunch() { root.open(); }
        function onError(error) {
            console.warn("greetd:", error);
            root.opening = false;
            root.fail("The login service reported a problem");
        }
    }

    // The circle closes first, then the session starts.
    Timer {
        id: leave
        interval: 750
        onTriggered: {
            if (root.preview)
                again.start();
            else
                // greetd joins these words with spaces and gives them to a shell,
                // so each one must stay a plain word.
                Greetd.launch([root.info.start].concat(root.session.command.trim().split(/\s+/)), ["XDG_SESSION_TYPE=wayland"], true);
        }
    }
    // Forgets a half-typed password after a while.
    Timer {
        id: rest
        interval: 25000
        onTriggered: {
            if (root.busy || root.opening)
                return;
            root.edit("");
            root.awake = false;
        }
    }

    // Only for "sh try.sh greeter": any password works, "no" shows the error.
    Timer {
        id: pretend
        interval: 900
        onTriggered: root.typed === "no" ? root.fail("Wrong password, try again") : root.open()
    }
    Timer {
        id: again
        interval: 1800
        onTriggered: {
            root.opening = false;
            root.awake = false;
        }
    }

    // Folded into a tablet, there are no keys to type with.
    property bool tablet: false
    // The keyboard on the screen: by itself in a tablet, or when you ask for it.
    property bool keys: false
    onTabletChanged: keys = tablet
    Process {
        running: true
        command: ["sh", "-c", "command -v halfmoon-touch >/dev/null || exit 0; exec halfmoon-touch"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("tablet "))
                    root.tablet = line.trim() === "tablet 1";
            }
        }
    }
    Process {
        running: (root.info.videos ?? "") !== ""
        command: ["find", "-L", root.info.videos ?? "", "-maxdepth", "2", "-type", "f", "(", "-iname", "*.mp4", "-o", "-iname", "*.webm",
            "-o", "-iname", "*.mkv", "-o", "-iname", "*.mov", "-o", "-iname", "*.m4v", ")"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.trim().split("\n").filter(l => l !== "").sort();
                root.at = Math.floor(Math.random() * found.length);
                root.videos = found;
                root.searched = true;
            }
        }
    }
    Process {
        running: (root.info.sessions ?? "") !== ""
        command: ["sh", Quickshell.shellPath("scripts/sessions.sh"), root.info.sessions ?? ""]
        stdout: StdioCollector {
            onStreamFinished: root.sessions = text.trim().split("\n").map(l => l.split("\t")).filter(f => f.length === 3)
                .map(f => ({ id: f[0], name: f[1], command: f[2] }))
        }
    }
}
