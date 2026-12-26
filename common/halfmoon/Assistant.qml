import QtQuick
import "lib/logic.js" as Logic
import "lib/settings.js" as Check

// Your own Ollama model, in a drawer on the left.
Item {
    id: root
    property bool open: false
    property string view: "chat"       // chat, models, chats, skills, folders, pick, manner, memory, routines or more
    property string deleting: ""       // the chat, or "all", waiting for a second click
    readonly property bool empty: Ollama.messages.count === 0
    // The answer Nival sits on: always the latest one.
    readonly property int seat: {
        for (let i = Settings.mascot === "none" ? -1 : Ollama.messages.count - 1; i >= 0; i--) {
            const m = Ollama.messages.get(i);
            if (!m.mine && ["text", "ask", "write"].includes(m.kind))
                return i;
        }
        return -1;
    }
    // Files dropped here and not sent yet: { name, kind, data, note }
    property var attached: []
    readonly property real floor: ask.y - (attached.length > 0 ? 46 : 0)

    function attach(name, kind, data) {
        if (attached.length >= 5)
            return;
        attached = attached.concat([{ name: name, kind: kind, data: data }]);
        view = "chat";
        field.forceActiveFocus();
    }
    // Takes what another window drops: files, or a piece of text.
    function receive(drop) {
        const paths = Logic.paths(drop.urls);
        if (paths.length > 0) {
            for (const p of paths.slice(0, 5))
                Tools.readFile(p, (kind, data) => attach(p.split("/").pop(), kind, data));
        } else if (drop.hasText && drop.text.trim() !== "") {
            attach("Dropped text", drop.text.length > 24000 ? "cut" : "text", drop.text.slice(0, 24000));
        }
    }

    width: open ? 420 : 0
    visible: width > 0.5
    Behavior on width { Spring { duration: 380 } }
    signal touched()                   // a click anywhere in it asks for the keyboard
    // A field cannot take the keyboard while it is still hidden.
    onVisibleChanged: if (visible) field.forceActiveFocus()
    onOpenChanged: {
        view = "chat";
        if (open) {
            Ollama.find();
            Tools.loadCopies();
            field.forceActiveFocus();
        }
    }

    function show(name) {
        view = view === name ? "chat" : name;
        deleting = "";
        if (view === "models") {
            inCloud = Ollama.cloud;
            Ollama.find();
        }
        if (view === "manner") {
            called.text = Settings.botName;
            note.text = Settings.botNote;
            called.forceActiveFocus();
            return;
        }
        field.forceActiveFocus();
    }
    // Leaving the page keeps what you typed, and lets the model read it ahead.
    property string before: ""
    property bool inCloud: false      // which list of models is shown
    onViewChanged: {
        if (before === "manner") {
            keepManner();
            Qt.callLater(Ollama.warm);
        }
        before = view;
    }
    function keepManner() {
        Settings.botName = Logic.oneLine(called.text, 24);
        Settings.botNote = note.text.trim();
    }
    function send() {
        view = "chat";
        const good = attached.filter(a => a.kind !== "error");
        if (good.length > 0 ? Ollama.askAbout(field.text, good) : Ollama.ask(field.text)) {
            field.text = "";
            attached = [];
        }
    }
    function lookAtScreen() {
        const question = field.text.trim();
        field.text = "";
        view = "chat";
        Ollama.explainScreen(question);
    }
    function lookAtCopy() {
        view = "chat";
        Ollama.explainCopy();
    }
    function lookAtDay() {
        view = "chat";
        Ollama.ask("What is on my calendar today and tomorrow?", { shown: "What is on my day?", needsTools: true });
    }
    function lookAtComputer() {
        view = "chat";
        Ollama.ask("How is my computer doing?", { needsTools: true });
    }
    function abilities(name) {
        const can = Ollama.abilities[name];
        if (!can)
            return "";
        const acts = can.includes("tools");
        const sees = can.includes("vision");
        return acts && sees ? "Does things, sees pictures" : acts ? "Does things" : sees ? "Sees pictures" : "Only talks";
    }

    Timer {
        running: root.deleting !== ""
        interval: 4000
        onTriggered: root.deleting = ""
    }

    Corner {
        at: "bottomLeft"
        y: -height
        size: Math.min(20, root.width)
    }
    Corner {
        at: "topLeft"
        y: root.height
        size: Math.min(20, root.width)
    }
    Rectangle {
        anchors.fill: parent
        clip: true
        color: Theme.panel
        topRightRadius: 26
        bottomRightRadius: 26

        Item {
            anchors.right: parent.right
            width: 420
            height: parent.height

            // Header
            Icon { x: 16; y: 23; visible: !small.visible; name: "spark"; size: 20; color: Theme.accent }
            Mascot {
                id: small
                x: 6
                y: 1
                // Calm up here. The one in the chat shows what is going on.
                mood: root.empty || Ollama.mood === "sleep" ? Ollama.mood : "ready"
                visible: Settings.mascot !== "none" && !(empty.visible && large.visible)
                TapHandler { onTapped: Ollama.cheer() }
            }
            Press {
                x: small.visible ? 62 : 38
                y: 16
                width: Math.min(title.implicitWidth + 16, headerButtons.x - x - 8)
                height: 34
                onClicked: root.show("manner")
                Heading { id: title; x: 8; width: Math.min(implicitWidth, parent.width - 16); height: parent.height; text: Persona.name; elide: Text.ElideRight }
            }
            Row {
                id: headerButtons
                x: parent.width - width - 16
                y: 16
                spacing: 8
                TextButton {
                    height: 34
                    active: root.view === "skills"
                    text: "Skills"
                    onClicked: root.show("skills")
                }
                TextButton {
                    height: 34
                    active: Settings.docked
                    text: Settings.docked ? "Docked" : "Dock"
                    onClicked: Settings.docked = !Settings.docked
                }
                IconButton {
                    idle: Theme.raised
                    icon: "x"
                    iconSize: 15
                    onClicked: Ui.assistant = false
                }
            }
            Press {
                x: 16
                y: 62
                width: buttons.x - x - 8
                height: 38
                radius: 11
                idle: Theme.raised
                active: root.view === "models"
                onClicked: root.show("models")
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: Ollama.cloud ? "cloud" : "chip"; size: 16; color: root.view === "models" ? Theme.ink : Ollama.cloud ? Theme.accent : Theme.dim }
                Label {
                    x: 36
                    width: parent.width - 62
                    height: parent.height
                    font.weight: Font.DemiBold
                    text: !Ollama.ready ? "Ollama is off" : Ollama.model !== "" ? Ollama.model : "No model"
                    color: root.view === "models" ? Theme.ink : Theme.text
                    elide: Text.ElideRight
                }
                Icon { x: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 14; color: root.view === "models" ? Theme.ink : Theme.dim }
            }
            Row {
                id: buttons
                x: parent.width - width - 16
                y: 62
                spacing: 8
                NamedButton {
                    icon: "plus"
                    text: "New"
                    onClicked: {
                        Ollama.clear();
                        root.attached = [];
                        root.view = "chat";
                        field.forceActiveFocus();
                    }
                }
                NamedButton {
                    icon: "chat"
                    text: "Chats"
                    active: root.view === "chats"
                    onClicked: root.show("chats")
                }
            }

            // An empty chat
            Column {
                id: empty
                x: 16
                y: Math.max(112, 112 + (root.floor - 112 - height) / 2)
                visible: root.view === "chat" && root.empty
                spacing: 8
                Mascot {
                    id: large
                    visible: Settings.mascot !== "none" && root.floor > 680
                    size: 116
                    TapHandler { onTapped: Ollama.cheer() }
                }
                Label { font.pixelSize: Theme.px(21); font.weight: Font.Bold; text: Persona.named ? "I am " + Persona.name + ". What do you need?" : "What do you need?"; width: 388; elide: Text.ElideRight }
                Label {
                    width: 388
                    wrapMode: Text.WordWrap
                    lineHeight: 1.2
                    bottomPadding: 8
                    text: Ollama.cloud ? "What you type, drop or show here goes to " + Cloud.name + "." + (Settings.cloudLooks ? " It may also look at your calendar, files and windows." : "")
                        : !Ollama.reachable ? "Ollama is not answering at " + Ollama.base + ". Start it to begin."
                        : "Type a question, tell me to do something, or start with one of these."
                    color: Theme.dim
                }
                StartCard { icon: "screen"; title: "Explain my screen"; note: "Select an area, then read what it means"; onClicked: root.lookAtScreen() }
                StartCard { icon: "clip"; title: "Explain what I copied"; note: Tools.copies.length > 0 ? Tools.copies[0].text : "Nothing copied yet"; onClicked: root.lookAtCopy() }
                StartCard { icon: "cal"; visible: Ollama.mayLook; title: "What is on my day?"; note: "Reads your calendar"; onClicked: root.lookAtDay() }
                StartCard { icon: "chip"; title: "How is my computer doing?"; note: "Heat, memory, graphics card"; onClicked: root.lookAtComputer() }
                StartCard {
                    visible: Tools.rebuildFailed
                    icon: "flake"
                    title: "Explain the rebuild error"
                    note: "Your last rebuild failed"
                    onClicked: Ollama.explainRebuild()
                }
                Label {
                    width: 388
                    wrapMode: Text.WordWrap
                    topPadding: 8
                    font.pixelSize: Theme.px(13)
                    text: "Or drop a file here. Everything it can do is under Skills, at the top."
                    color: Theme.dim
                }
            }

            // The chat
            Flickable {
                id: list
                // Follows the answer only while you are at the bottom. Scroll
                // up and it stays put, come back down and it follows again.
                property bool follow: true
                readonly property real end: Math.max(0, contentHeight - height)
                x: 16
                y: 112
                width: 388
                height: tools.y - y - 12
                visible: root.view === "chat" && !root.empty
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: Math.max(height, thread.implicitHeight)
                onContentYChanged: follow = contentY >= end - 20
                onEndChanged: if (follow) contentY = end
                Column {
                    id: thread
                    width: 380
                    y: Math.max(0, list.height - implicitHeight)
                    spacing: 10
                    Repeater {
                        model: Ollama.messages
                        // Asking something always brings you to the bottom.
                        onItemAdded: {
                            list.follow = true;
                            list.contentY = list.end;
                        }
                        ChatMessage { seated: index === root.seat }
                    }
                }
            }
            Row {
                id: tools
                x: 16
                y: root.floor - 48
                visible: root.view === "chat" && !root.empty
                spacing: 8
                NamedButton { width: 124; icon: "screen"; text: "My screen"; onClicked: root.lookAtScreen() }
                NamedButton { width: 124; icon: "clip"; text: "My copy"; onClicked: root.lookAtCopy() }
                NamedButton { width: 124; icon: "cal"; text: "My day"; onClicked: root.lookAtDay() }
            }

            // Your models
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "models"
                Row {
                    spacing: 8
                    TextButton { width: 190; height: 38; active: !root.inCloud; text: Ollama.far ? "Your other computer" : "This computer"; onClicked: root.inCloud = false }
                    TextButton { width: 190; height: 38; active: root.inCloud; text: "Cloud"; onClicked: root.inCloud = true }
                }
                CloudModels {
                    y: 50
                    width: parent.width
                    height: parent.height - y
                    visible: root.inCloud
                    onChosen: root.show("chat")
                }
                ListView {
                    y: 50
                    visible: !root.inCloud
                    width: parent.width
                    height: parent.height - y - options.implicitHeight - 12
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: Ollama.installed
                    delegate: Press {
                        id: one
                        required property var modelData
                        readonly property bool on: !Ollama.cloud && modelData.name === Ollama.model
                        width: ListView.view.width
                        height: 62
                        radius: 14
                        idle: on ? Theme.raised : Theme.deep
                        onClicked: {
                            Ollama.choose(modelData.name);
                            root.show("chat");
                        }
                        Label { x: 14; y: 11; width: parent.width - 110; font.pixelSize: Theme.px(15); font.weight: Font.Bold; text: one.modelData.name; elide: Text.ElideRight }
                        Label {
                            x: 14
                            y: 34
                            width: parent.width - 110
                            font.pixelSize: Theme.px(13)
                            text: [root.abilities(one.modelData.name), Ollama.inMemory.includes(one.modelData.name) ? "loaded" : ""].filter(t => t !== "").join(", ")
                            color: Theme.dim
                            elide: Text.ElideRight
                        }
                        Label {
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            mono: true
                            font.pixelSize: Theme.px(13)
                            text: one.modelData.gb.toFixed(1) + " GB"
                            color: Theme.dim
                        }
                    }
                }
                Label {
                    y: 56
                    visible: !root.inCloud && Ollama.installed.length === 0
                    text: Ollama.reachable ? "No model installed yet." : "Start Ollama to see your models."
                    color: Theme.dim
                }
                Column {
                    id: options
                    visible: !root.inCloud
                    anchors.bottom: parent.bottom
                    width: parent.width
                    spacing: 10
                    ToggleRow { width: parent.width; text: "Use its skills"; on: Settings.skills; onFlipped: Settings.skills = !Settings.skills }
                    ToggleRow { width: parent.width; visible: Ollama.slow && Settings.skills; text: "Only the skills a question needs"; on: Settings.lean; onFlipped: Settings.lean = !Settings.lean }
                    ToggleRow { width: parent.width; text: "Get ready when the panel opens"; on: Settings.preload; onFlipped: Settings.preload = !Settings.preload }
                    Row {
                        spacing: 8
                        TextButton { height: 34; size: 13; text: "More settings"; onClicked: root.show("more") }
                        TextButton { height: 34; size: 13; visible: Ollama.reachable && Ollama.own !== ""; width: Math.min(implicitWidth, 250); clip: true; text: Ollama.loaded ? "Unload " + Ollama.loaded.name : "Load it now"; onClicked: Ollama.loaded ? Ollama.unload() : Ollama.load() }
                    }
                    ToggleRow { width: parent.width; visible: Ollama.canThink; text: "Think before answering"; on: Settings.think; onFlipped: Settings.think = !Settings.think }
                    Label {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.px(12)
                        color: Theme.dim
                        text: {
                            const p = Ollama.pace?.cloud ? null : Ollama.pace;
                            if (!Settings.preload && !p)
                                return "The model loads with your first question, so that one takes longer. Until then the memory stays free.";
                            const where = !Ollama.loaded ? "" : Ollama.loaded.slow ? "Running on the processor, which is slow. " : "Running on the graphics card. ";
                            return where + (p ? "Last answer: " + (p.loading > 1 ? p.loading.toFixed(0) + " s to load, " : "") + p.reading.toFixed(1) + " s to read " + p.read + " tokens, " + p.writing.toFixed(1) + " s to write " + p.wrote + "."
                                : "Without skills it only talks, but starts faster. Thinking helps with hard questions, and is much slower.");
                        }
                    }
                }
            }

            // What it can do
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "skills"
                Heading { height: 26; text: "What I can do" }
                Label {
                    y: 30
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.px(13)
                    text: Ollama.canAct ? "Click an example to put it in the box below, then change it as you like." : Ollama.model + " can only talk and read. Pick a model that \"does things\" to use the rest."
                    color: Ollama.canAct ? Theme.dim : Theme.warn
                }
                Flickable {
                    y: 74
                    width: parent.width
                    height: parent.height - y
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: abilitiesList.implicitHeight
                    Column {
                        id: abilitiesList
                        width: 388
                        spacing: 8
                        Repeater {
                            model: Skills.guide
                            Rectangle {
                                id: skill
                                required property var modelData
                                width: 388
                                height: inside.implicitHeight + 26
                                radius: 16
                                color: Theme.deep
                                Icon { x: 14; y: 15; name: skill.modelData.icon; size: 19; color: Theme.accent }
                                Column {
                                    id: inside
                                    x: 46
                                    y: 13
                                    width: 328
                                    spacing: 4
                                    Label { font.pixelSize: Theme.px(15); font.weight: Font.Bold; text: skill.modelData.title }
                                    Label { width: parent.width; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(13); text: skill.modelData.note; color: Theme.dim }
                                    Flow {
                                        width: parent.width
                                        topPadding: 4
                                        spacing: 6
                                        visible: skill.modelData.tries.length > 0
                                        TextButton {
                                            visible: (skill.modelData.view ?? "") !== ""
                                            height: 30
                                            size: 13
                                            active: true
                                            text: skill.modelData.button ?? ""
                                            onClicked: root.show(skill.modelData.view)
                                        }
                                        TextButton {
                                            visible: skill.modelData.folders ?? false
                                            height: 30
                                            size: 13
                                            active: true
                                            text: Writer.allowed.length + Writer.readable.length === 0 ? "Choose the folders" : "Your folders"
                                            onClicked: root.show("folders")
                                        }
                                        Repeater {
                                            model: skill.modelData.tries
                                            TextButton {
                                                required property string modelData
                                                height: 30
                                                size: 13
                                                text: modelData
                                                onClicked: {
                                                    field.text = modelData;
                                                    field.forceActiveFocus();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            MemoryList { x: 16; y: 116; width: 388; height: ask.y - y - 12; visible: root.view === "memory" }
            // What you set once and forget
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "more"
                Flickable {
                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: more.implicitHeight
                    Column {
                        id: more
                        width: 388
                        spacing: 8
                        Repeater {
                            model: [
                                { title: "Translate to", kind: "text", keys: ["languages"], check: Check.line, get: () => Config.languages[0] ?? "English", set: v => Config.change("languages", [v, Config.languages[1] ?? "French"]) },
                                { title: "And from that language to", kind: "text", keys: ["languages"], check: Check.line, get: () => Config.languages[1] ?? "French", set: v => Config.change("languages", [Config.languages[0] ?? "English", v]) },
                                Config.row("context", "How much of a chat it keeps in mind", "More uses more memory on the graphics card, and is slower", "pick", { choices: [[4096, "Little"], [8192, "Normal"], [16384, "Much"], [32768, "Very much"]] }),
                                Config.row("ollamaUrl", "Address of Ollama", "", "text", { check: t => Check.address(t, false) }),
                                Config.row("ollamaFar", "Ollama on another computer", "Used whenever it answers. Leave it empty to stay on this one", "text", { hint: "http://192.168.1.20:11434", check: t => Check.address(t, true) }),
                                Config.row("searchUrl", "Address of the search engine", "A SearXNG of yours. halfmoon.nix starts one", "text", { check: t => Check.address(t, false) })
                            ]
                            SettingRow {
                                required property var modelData
                                width: more.width
                                row: modelData
                            }
                        }
                        TextButton { height: 40; active: true; text: "Done"; onClicked: root.show("models") }
                    }
                }
            }
            RoutineList { x: 16; y: 116; width: 388; height: ask.y - y - 12; visible: root.view === "routines" }

            // Where it may write. Only a click here changes it.
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "folders"
                Heading { height: 26; text: "Its folders" }
                Flickable {
                    y: 34
                    width: parent.width
                    height: parent.height - y - 50
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: folderLists.implicitHeight
                    Column {
                        id: folderLists
                        width: 388
                        spacing: 6
                        Repeater {
                            model: [
                                { from: "read", title: "May read", none: "Nothing yet.", note: "Here it can look at names and read files, without asking.", icon: "note" },
                                { from: "write", title: "May write", none: "Nowhere yet.", note: "Here it can write, and still asks you for every file.", icon: "file" },
                                { from: "never", title: "Never here", none: "", note: "Closed for both, even inside an allowed folder. Hidden folders and your system always are.", icon: "lock" }
                            ]
                            Column {
                                id: part
                                required property var modelData
                                readonly property var folders: modelData.from === "read" ? Writer.readable : modelData.from === "write" ? Writer.allowed : Writer.keptOut
                                width: 388
                                spacing: 6
                                Heading { height: 34; text: part.modelData.title }
                                Label {
                                    width: parent.width
                                    wrapMode: Text.WordWrap
                                    bottomPadding: 4
                                    font.pixelSize: Theme.px(13)
                                    text: part.folders.length === 0 && part.modelData.none !== "" ? part.modelData.none : part.modelData.note
                                    color: Theme.dim
                                }
                                Repeater {
                                    model: part.folders
                                    Rectangle {
                                        id: place
                                        required property string modelData
                                        readonly property bool shut: part.modelData.from === "never"
                                        width: 388
                                        height: 44
                                        radius: 14
                                        color: Theme.deep
                                        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: part.modelData.icon; size: 16; color: place.shut ? Theme.warn : Theme.accent }
                                        Label { x: 40; width: parent.width - 86; height: parent.height; text: Writer.nice(place.modelData) + (!place.shut && Writer.covered(place.modelData) ? " (kept out below)" : ""); elide: Text.ElideMiddle }
                                        IconButton {
                                            anchors.right: parent.right
                                            anchors.rightMargin: 6
                                            anchors.verticalCenter: parent.verticalCenter
                                            icon: "x"
                                            iconSize: 13
                                            onClicked: Writer.forget(place.modelData, part.modelData.from)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                NamedButton {
                    anchors.bottom: parent.bottom
                    width: 388
                    icon: "plus"
                    text: "Choose a folder"
                    onClicked: {
                        Writer.problem = "";
                        root.show("pick");
                    }
                }
            }
            // Choosing one
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "pick"
                FilesModel { id: browser }
                Connections {
                    target: Writer
                    function onChosen() { if (root.view === "pick") root.show("folders"); }
                }
                IconButton { idle: Theme.raised; icon: "prev"; iconSize: 15; onClicked: browser.up() }
                Label { x: 44; width: parent.width - 44; height: 34; font.weight: Font.Bold; text: Writer.nice(browser.path); elide: Text.ElideLeft }
                ListView {
                    id: folders
                    y: 44
                    width: parent.width
                    height: parent.height - y - 88
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: browser.entries.filter(e => e.folder && !e.name.startsWith("."))
                    delegate: ListRow {
                        required property var modelData
                        width: ListView.view.width
                        icon: "file"
                        text: modelData.name
                        onClicked: browser.go(modelData.path)
                    }
                }
                Label { y: 52; visible: folders.count === 0; text: "No folder inside this one."; color: Theme.dim }
                Label {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 46
                    width: parent.width
                    height: 34
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.px(13)
                    text: Writer.problem !== "" ? Writer.problem + "." : "For the folder named at the top:"
                    color: Writer.problem !== "" ? Theme.warn : Theme.dim
                }
                Row {
                    anchors.bottom: parent.bottom
                    spacing: 8
                    TextButton { width: 124; height: 38; active: true; text: "May read"; onClicked: Writer.choose(browser.path, "read") }
                    TextButton { width: 124; height: 38; active: true; text: "May write"; onClicked: Writer.choose(browser.path, "write") }
                    TextButton { width: 124; height: 38; text: "Never here"; onClicked: Writer.choose(browser.path, "never") }
                }
            }

            // Its name and how it talks
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "manner"
                Flickable {
                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: manner.implicitHeight
                    Column {
                        id: manner
                        width: 388
                        spacing: 8
                        Heading { height: 26; text: "Name" }
                        Rectangle {
                            width: parent.width
                            height: 46
                            radius: 14
                            color: Theme.deep
                            Field { id: called; x: 14; width: parent.width - 28; height: parent.height; maximumLength: 24; hint: "What do you call it?"; onAccepted: root.show("manner") }
                        }
                        Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "Mascot" }
                        Row {
                            spacing: 8
                            Repeater {
                                model: [["ice", "Ice"], ["theme", "Your colours"], ["none", "None"]]
                                TextButton {
                                    required property var modelData
                                    width: 124
                                    height: 40
                                    active: Settings.mascot === modelData[0]
                                    text: modelData[1]
                                    onClicked: Settings.mascot = modelData[0]
                                }
                            }
                        }
                        ToggleRow { width: parent.width; height: 36; visible: Settings.mascot !== "none"; text: "Dress for the season"; on: Settings.dress; onFlipped: Settings.dress = !Settings.dress }
                        Row {
                            spacing: 8
                            TextButton { width: 190; height: 40; text: "What it knows"; onClicked: root.show("memory") }
                            TextButton { width: 190; height: 40; text: "Your routines"; onClicked: root.show("routines") }
                        }
                        Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "How it talks" }
                        Flow {
                            width: parent.width
                            spacing: 8
                            Repeater {
                                model: Persona.styles
                                Press {
                                    id: style
                                    required property var modelData
                                    width: 190
                                    height: 54
                                    radius: 14
                                    idle: Theme.deep
                                    active: Persona.style.id === modelData.id
                                    onClicked: Settings.botStyle = modelData.id
                                    Label { x: 14; y: 8; text: style.modelData.name; font.weight: Font.Bold; color: style.ink }
                                    Label { x: 14; y: 29; width: parent.width - 22; font.pixelSize: Theme.px(12); text: style.modelData.note; color: style.active ? Theme.ink : Theme.dim; elide: Text.ElideRight }
                                }
                            }
                        }
                        Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "Answers" }
                        Row {
                            spacing: 8
                            Repeater {
                                model: Persona.lengths
                                TextButton {
                                    required property var modelData
                                    width: 124
                                    height: 40
                                    active: Persona.size.id === modelData.id
                                    text: modelData.name
                                    onClicked: Settings.botLength = modelData.id
                                }
                            }
                        }
                        Heading { height: 36; verticalAlignment: Text.AlignBottom; text: "In your own words" }
                        Rectangle {
                            width: parent.width
                            height: 110
                            radius: 14
                            color: Theme.deep
                            TextEdit {
                                id: note
                                x: 14
                                y: 12
                                width: parent.width - 28
                                height: parent.height - 24
                                clip: true
                                wrapMode: TextEdit.Wrap
                                textFormat: TextEdit.PlainText
                                selectByMouse: true
                                color: Theme.text
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.ink
                                font.family: Config.font
                                font.pixelSize: Theme.px(14)
                                Label { anchors.fill: parent; visible: note.text === ""; wrapMode: Text.WordWrap; font.pixelSize: Theme.px(14); color: Theme.dim; text: "For example: call me captain, love space, never use emoji" }
                            }
                        }
                        Label {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            font.pixelSize: Theme.px(12)
                            color: Theme.dim
                            text: "This changes how it sounds, not what it may do. Small models follow short wishes best. Start a new chat to hear the difference."
                        }
                        TextButton { height: 40; active: true; text: "Done"; onClicked: root.show("manner") }
                    }
                }
            }

            // Saved chats
            Item {
                x: 16
                y: 116
                width: 388
                height: ask.y - y - 12
                visible: root.view === "chats"
                Heading { height: 34; text: "Saved chats" }
                TextButton {
                    anchors.right: parent.right
                    visible: Chats.list.length > 0
                    height: 34
                    size: 13
                    active: root.deleting === "all"
                    text: active ? "Delete every chat?" : "Delete all"
                    onClicked: {
                        if (!active) {
                            root.deleting = "all";
                            return;
                        }
                        root.deleting = "";
                        Ollama.clear();
                        Chats.removeAll();
                    }
                }
                ListView {
                    y: 42
                    width: parent.width
                    height: parent.height - y
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: Chats.list
                    delegate: Item {
                        id: past
                        required property var modelData
                        width: ListView.view.width
                        height: 56
                        Press {
                            width: parent.width - 84
                            height: parent.height
                            radius: 14
                            idle: past.modelData.id === Ollama.chatId ? Theme.raised : Theme.deep
                            onClicked: {
                                Ollama.openChat(past.modelData.id);
                                root.view = "chat";
                                field.forceActiveFocus();
                            }
                            Label { x: 12; y: 8; width: parent.width - 24; font.weight: Font.DemiBold; text: past.modelData.title; elide: Text.ElideRight; maximumLineCount: 1 }
                            Label { x: 12; y: 31; font.pixelSize: Theme.px(13); text: Qt.formatDateTime(new Date(past.modelData.time), "d MMM, HH:mm"); color: Theme.dim }
                        }
                        TextButton {
                            anchors.right: parent.right
                            width: 78
                            height: parent.height
                            radius: 14
                            size: 13
                            active: root.deleting === past.modelData.id
                            text: active ? "Sure?" : "Delete"
                            onClicked: {
                                if (active) {
                                    root.deleting = "";
                                    Ollama.removeChat(past.modelData.id);
                                } else {
                                    root.deleting = past.modelData.id;
                                }
                            }
                        }
                    }
                }
                Label {
                    y: 48
                    width: parent.width
                    visible: Chats.list.length === 0
                    wrapMode: Text.WordWrap
                    text: "No saved chat. Your next one is saved here by itself."
                    color: Theme.dim
                }
            }

            // What you dropped, waiting for your question
            ListView {
                id: chips
                x: 16
                y: ask.y - 44
                width: 388
                height: 36
                visible: root.attached.length > 0
                orientation: ListView.Horizontal
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.attached
                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    required property int index
                    readonly property bool bad: modelData.kind === "error"
                    width: Math.min(bad ? 388 : 220, chipText.implicitWidth + 74)
                    height: 36
                    radius: 11
                    color: Theme.raised
                    Icon { x: 11; anchors.verticalCenter: parent.verticalCenter; name: chip.modelData.kind === "image" ? "image" : "note"; size: 15; color: chip.bad ? Theme.warn : Theme.accent }
                    Label {
                        id: chipText
                        x: 34
                        width: parent.width - 70
                        height: parent.height
                        font.pixelSize: Theme.px(13)
                        text: chip.modelData.name + (chip.bad ? ": " + chip.modelData.data : chip.modelData.kind === "cut" ? " (first part)" : "")
                        color: chip.bad ? Theme.warn : Theme.text
                        elide: Text.ElideRight
                    }
                    IconButton {
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 28
                        icon: "x"
                        iconSize: 12
                        onClicked: root.attached = root.attached.filter((_, i) => i !== chip.index)
                    }
                }
            }

            // Message box
            Rectangle {
                id: ask
                x: 16
                y: parent.height - 70
                width: 388
                height: 54
                radius: 16
                color: Theme.deep
                Field {
                    id: field
                    x: 16
                    width: parent.width - 72
                    height: parent.height
                    hint: root.attached.length > 0 ? "What about it?" : Persona.named ? "Ask " + Persona.name + ", or say what to do" : "Ask, or tell me what to do"
                    onAccepted: root.send()
                    Keys.onEscapePressed: {
                        if (root.view !== "chat")
                            root.view = "chat";
                        else
                            Ui.assistant = false;
                    }
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    radius: 12
                    active: true
                    icon: Ollama.busy ? "stop" : "send"
                    onClicked: Ollama.busy ? Ollama.stop() : root.send()
                }
            }

            // On top, so it notices every click. It lets them through.
            Item {
                anchors.fill: parent
                PointHandler { onActiveChanged: if (active) root.touched() }
            }
            DropArea {
                id: landing
                anchors.fill: parent
                onEntered: drag => {
                    if (!drag.hasUrls && !drag.hasText)
                        drag.accepted = false;
                }
                onDropped: drop => {
                    root.receive(drop);
                    drop.accept(Qt.CopyAction);
                }
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 10
                visible: landing.containsDrag
                radius: 20
                color: Qt.alpha(Theme.deep, 0.92)
                border.width: 2
                border.color: Theme.accent
                Column {
                    anchors.centerIn: parent
                    spacing: 12
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "down"; size: 34; color: Theme.accent }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Theme.px(17); font.weight: Font.Bold; text: "Drop it here" }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Text, code, PDF, Word or pictures"; color: Theme.dim }
                }
            }
        }
    }
}
