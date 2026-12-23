import QtQuick
import Quickshell
import Quickshell.Services.UPower

Item {
    id: root

    required property var login
    property bool main: true
    readonly property bool awake: login.awake && !login.opening
    // Says why there is no video, instead of leaving a plain background.
    readonly property string problem: login.videoProblem !== "" ? login.videoProblem
        : video.status === Loader.Error ? "Video support is missing (QtMultimedia)"
        : late.passed && !(video.item?.ready ?? false) ? "The video is not starting" : ""

    Component.onCompleted: if (main) input.forceActiveFocus()

    Item {
        id: stage
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Theme.deep
        }
        Loader {
            id: video
            anchors.fill: parent
            source: root.login.video !== "" ? "GreetVideo.qml" : ""
            opacity: item?.ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 700 } }
        }
        Binding {
            target: video.item
            property: "file"
            value: root.login.video
            when: video.item !== null
        }
        Connections {
            target: video.item
            ignoreUnknownSignals: true
            // One screen decides for both.
            function onFailed() { if (root.main) root.login.skipBroken(); }
            function onReadyChanged() { if (root.main && video.item.ready) look.restart(); }
        }
    }
    Timer {
        id: late
        property bool passed: false
        interval: 7000
        running: root.login.video !== ""
        onTriggered: passed = true
    }

    // A moment into the video, one small frame decides the colours.
    Timer {
        id: look
        property int turn: 0
        interval: 1500
        onTriggered: video.item?.grabToImage(result => {
            turn++;
            const path = Quickshell.statePath("frame-" + turn % 2 + ".png");
            if (result.saveToFile(path))
                Theme.picture = path;
        }, Qt.size(128, 72))
    }

    HoverHandler {
        id: mouse
        property point last: Qt.point(-1, -1)
        cursorShape: root.awake ? Qt.ArrowCursor : Qt.BlankCursor
        onPointChanged: {
            const p = point.position;
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) < 4)
                return;
            const first = last.x < 0;
            last = Qt.point(p.x, p.y);
            if (!first)
                root.login.wake();
        }
    }
    TapHandler { onTapped: root.login.wake() }

    // Always listening, so the first letter you type already counts.
    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        text: root.login.typed
        onTextEdited: {
            root.login.edit(text);
            text = Qt.binding(() => root.login.typed);
        }
        onAccepted: root.login.submit()
        Keys.onPressed: event => {
            root.login.wake();
            if (event.key === Qt.Key_Escape)
                root.login.edit("");
            event.accepted = event.key === Qt.Key_Escape || event.key === Qt.Key_Tab;
        }
    }

    // Dark lettering over a bright video, light lettering over a dark one.
    ColorQuantizer {
        id: tones
        source: Theme.picture !== "" ? "file://" + Theme.picture : ""
        depth: 3
        rescaleSize: 64
    }
    readonly property bool bright: tones.colors.length > 0
        && tones.colors.reduce((sum, c) => sum + 0.3 * c.r + 0.59 * c.g + 0.11 * c.b, 0) / tones.colors.length > 0.56
    readonly property color lettering: bright ? Theme.deep : Theme.text
    readonly property color shade: Qt.alpha(bright ? Theme.text : Theme.deep, 0.55)
    // Everything grows with the screen.
    readonly property real k: Math.max(0.7, Math.min(root.width / 1920, root.height / 1080))

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Everything sits on the left, so the middle of the video stays free.
    readonly property real margin: Math.round(110 * k)
    Column {
        id: form
        visible: root.main
        enabled: !root.login.opening
        x: root.margin + shake.offset
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(14 * root.k)

        GreetText {
            font.pixelSize: Math.round(120 * root.k)
            font.letterSpacing: -3 * root.k
            text: Config.clock24 ? Qt.formatDateTime(clock.date, "HH:mm") : Qt.formatDateTime(clock.date, "h:mm AP").replace(/ .*/, "")
            color: root.lettering
            shade: root.shade
        }
        GreetText {
            font.pixelSize: Math.round(26 * root.k)
            text: clock.date.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")
            color: root.lettering
            shade: root.shade
        }
        Item { width: 1; height: Math.round(20 * root.k) }

        // Moves in hard steps, like an old game.
        SequentialAnimation {
            id: shake
            property real offset: 0
            running: root.login.wrong
            PropertyAction { target: shake; property: "offset"; value: -12 }
            PauseAnimation { duration: 60 }
            PropertyAction { target: shake; property: "offset"; value: 12 }
            PauseAnimation { duration: 60 }
            PropertyAction { target: shake; property: "offset"; value: -8 }
            PauseAnimation { duration: 60 }
            PropertyAction { target: shake; property: "offset"; value: 8 }
            PauseAnimation { duration: 60 }
            PropertyAction { target: shake; property: "offset"; value: 0 }
        }

        PixelSlot {
            icon: "user"
            k: root.k
            GreetText {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                elide: Text.ElideRight
                font.pixelSize: Math.round(21 * root.k)
                text: root.login.user.title
                color: Theme.ink
            }
            // With several people, a click goes to the next one.
            HoverHandler { enabled: root.login.users.length > 1; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.login.nextUser() }
        }
        PixelSlot {
            icon: "lock"
            k: root.k
            alarm: root.login.wrong
            Row {
                id: beads
                readonly property real size: Math.round(12 * root.k)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(8 * root.k)
                Repeater {
                    model: Math.min(12, root.login.typed.length)
                    Rectangle {
                        id: bead
                        required property int index
                        width: beads.size
                        height: beads.size
                        color: Theme.ink
                        // While checking, a wave runs through them.
                        opacity: root.login.busy && wave.at % 12 !== index ? 0.4 : 1
                    }
                }
                Rectangle {
                    visible: root.login.typed !== "" && !root.login.busy
                    width: Math.round(4 * root.k)
                    height: beads.size
                    color: Theme.ink
                    opacity: wave.at % 10 < 5 ? 1 : 0
                }
            }
            GreetText {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.login.typed === ""
                font.pixelSize: Math.round(20 * root.k)
                text: root.login.hint
                color: Theme.ink
                opacity: 0.6
            }
            PixelIcon {
                x: parent.width + Math.round(16 * root.k)
                anchors.verticalCenter: parent.verticalCenter
                visible: root.login.typed !== "" && !root.login.busy
                name: "go"
                unit: Math.max(2, Math.round(2 * root.k))
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.login.submit() }
            }
        }
        GreetText {
            font.pixelSize: Math.round(17 * root.k)
            text: root.login.message !== "" ? root.login.message : root.login.preview ? "Preview: any word works, \"no\" fails" : " "
            color: root.lettering
            shade: root.shade
        }
        Timer {
            id: wave
            property int at: 0
            interval: 100
            running: root.login.typed !== ""
            repeat: true
            onTriggered: at++
        }
    }

    // Out of the way until you move the mouse.
    Item {
        id: extras
        anchors.fill: parent
        visible: root.main && opacity > 0
        enabled: root.awake
        opacity: root.awake ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Row {
            x: root.margin
            y: root.height - 76
            spacing: 10
            PixelButton {
                visible: root.login.sessions.length > 1
                text: root.login.session.name
                onClicked: root.login.nextSession()
            }
            PixelButton {
                visible: (root.login.info.keyboard ?? "") !== ""
                text: "Keys: " + root.login.info.keyboard
            }
            PixelButton {
                visible: UPower.displayDevice?.isLaptopBattery ?? false
                text: "Battery " + Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"
            }
        }
        Row {
            id: power
            property string asking: ""
            x: root.width - root.margin - width
            y: root.height - 76
            spacing: 10
            PixelButton {
                visible: root.login.videos.length > 1
                icon: "next"
                onClicked: root.login.nextVideo()
            }
            Repeater {
                model: [{ icon: "restart", action: "reboot" }, { icon: "power", action: "poweroff" }]
                PixelButton {
                    required property var modelData
                    icon: modelData.icon
                    active: power.asking === modelData.action
                    text: active ? "Sure?" : ""
                    onClicked: {
                        if (active && !root.login.preview)
                            Quickshell.execDetached(["systemctl", modelData.action]);
                        else
                            power.asking = modelData.action;
                    }
                }
            }
            Timer { running: power.asking !== ""; interval: 4000; onTriggered: power.asking = "" }
        }
    }
    GreetText {
        visible: root.main && root.problem !== "" && (root.awake || root.login.preview)
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - 64
        text: root.problem
        color: root.lettering
        shade: root.shade
    }

    // Logging in: the picture falls apart into blocks before the desktop starts.
    Loader {
        anchors.fill: parent
        active: root.login.opening
        sourceComponent: Component {
            Item {
                id: blocks
                readonly property int across: 24
                readonly property int down: 14
                Repeater {
                    model: blocks.across * blocks.down
                    Rectangle {
                        id: block
                        required property int index
                        readonly property int wait: Math.floor(Math.random() * 560)
                        x: Math.floor(index % blocks.across * root.width / blocks.across)
                        y: Math.floor(Math.floor(index / blocks.across) * root.height / blocks.down)
                        width: Math.ceil(root.width / blocks.across) + 1
                        height: Math.ceil(root.height / blocks.down) + 1
                        color: "#000000"
                        opacity: 0
                        SequentialAnimation on opacity {
                            PauseAnimation { duration: block.wait }
                            NumberAnimation { to: 1; duration: 90 }
                        }
                    }
                }
            }
        }
    }
}
