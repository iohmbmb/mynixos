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
        anchors.verticalCenterOffset: lift
        property real lift: root.login.keys ? -160 : 0
        Behavior on lift { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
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

        SequentialAnimation {
            id: shake
            property real offset: 0
            running: root.login.wrong
            NumberAnimation { target: shake; property: "offset"; to: -14; duration: 70 }
            NumberAnimation { target: shake; property: "offset"; to: 11; duration: 90 }
            NumberAnimation { target: shake; property: "offset"; to: -7; duration: 90 }
            NumberAnimation { target: shake; property: "offset"; to: 0; duration: 90 }
        }

        // One quiet card: who you are, a hairline, your password.
        Rectangle {
            id: card
            readonly property real line: Math.round(62 * root.k)
            readonly property real inset: Math.round(24 * root.k)
            readonly property real text: Math.round(62 * root.k)
            width: Math.round(420 * root.k)
            height: line * 2 + 1
            radius: Math.round(22 * root.k)
            color: Qt.alpha(Theme.panel, 0.74)
            border.width: 1
            property color edge: root.login.wrong ? Theme.warn : Qt.alpha(Theme.text, 0.14)
            Behavior on edge { ColorAnimation { duration: 180 } }
            border.color: edge

            Item {
                width: parent.width
                height: card.line
                Icon {
                    x: card.inset
                    anchors.verticalCenter: parent.verticalCenter
                    name: "user"
                    size: Math.round(20 * root.k)
                    color: Theme.dim
                }
                Label {
                    x: card.text
                    width: parent.width - x - card.inset
                    height: parent.height
                    font.pixelSize: Math.round(20 * root.k)
                    font.weight: Font.DemiBold
                    text: root.login.user.title
                    elide: Text.ElideRight
                }
                // With several people, a click goes to the next one.
                Icon {
                    x: parent.width - width - card.inset
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.login.users.length > 1
                    name: "down"
                    size: Math.round(18 * root.k)
                    color: Theme.dim
                }
                HoverHandler { enabled: root.login.users.length > 1; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.login.nextUser() }
            }
            Rectangle {
                x: card.inset
                y: card.line
                width: parent.width - card.inset * 2
                height: 1
                color: Qt.alpha(Theme.text, 0.14)
            }
            Item {
                y: card.line + 1
                width: parent.width
                height: card.line
                Icon {
                    x: card.inset
                    anchors.verticalCenter: parent.verticalCenter
                    name: "lock"
                    size: Math.round(20 * root.k)
                    color: root.login.wrong ? Theme.warn : root.login.typed !== "" ? Theme.accent : Theme.dim
                }
                Row {
                    id: beads
                    visible: !root.login.peek
                    readonly property real size: Math.round(9 * root.k)
                    x: card.text
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(9 * root.k)
                    opacity: 1
                    Repeater {
                        model: Math.min(14, root.login.typed.length)
                        Rectangle {
                            width: beads.size
                            height: beads.size
                            radius: width / 2
                            color: Theme.text
                            NumberAnimation on scale { from: 0; to: 1; duration: 200; easing.type: Easing.OutBack }
                        }
                    }
                    // Breathes while the password is checked.
                    SequentialAnimation on opacity {
                        running: root.login.busy
                        loops: Animation.Infinite
                        onStopped: beads.opacity = 1
                        NumberAnimation { to: 0.35; duration: 420; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 420; easing.type: Easing.InOutSine }
                    }
                }
                Label {
                    x: card.text
                    width: tools.x - x - Math.round(8 * root.k)
                    height: parent.height
                    visible: root.login.peek
                    textFormat: Text.PlainText
                    font.pixelSize: Math.round(18 * root.k)
                    text: root.login.peek ? root.login.typed : ""
                    // The end of a long one, where you are typing.
                    elide: Text.ElideLeft
                }
                // Touching the line brings the keyboard, a mouse click does not.
                TapHandler { acceptedDevices: PointerDevice.TouchScreen; onTapped: root.login.keys = true }
                Label {
                    x: card.text
                    height: parent.height
                    visible: root.login.typed === ""
                    font.pixelSize: Math.round(18 * root.k)
                    text: root.login.hint
                    color: Theme.dim
                }
                Row {
                    id: tools
                    anchors.right: parent.right
                    anchors.rightMargin: Math.round(11 * root.k)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(4 * root.k)
                    visible: opacity > 0
                    opacity: root.login.typed !== "" && !root.login.busy ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                    IconButton {
                        width: Math.round(40 * root.k)
                        height: width
                        radius: width / 2
                        icon: root.login.peek ? "eyeOff" : "eye"
                        iconSize: Math.round(18 * root.k)
                        onClicked: {
                            root.login.wake();
                            root.login.peek = !root.login.peek;
                        }
                    }
                    IconButton {
                        width: Math.round(40 * root.k)
                        height: width
                        radius: width / 2
                        active: true
                        icon: "send"
                        iconSize: Math.round(18 * root.k)
                        onClicked: root.login.submit()
                    }
                }
            }
        }
        GreetText {
            font.pixelSize: Math.round(17 * root.k)
            text: root.login.message !== "" ? root.login.message : root.login.preview ? "Preview: any word works, \"no\" fails" : " "
            color: root.lettering
            shade: root.shade
        }
    }

    IconButton {
        visible: board.visible
        x: board.x + board.width - width
        y: board.y - height - 12
        width: 46
        height: 46
        radius: 23
        idle: Qt.alpha(Theme.panel, 0.74)
        icon: "down"
        onClicked: {
            root.login.wake();
            root.login.keys = false;
        }
    }
    LockKeys {
        id: board
        visible: root.login.keys && root.main && !root.login.opening
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - implicitHeight - 24
        width: Math.min(root.width - 48, 980)
        lock: root.login
    }

    // Out of the way until you move the mouse.
    Item {
        id: extras
        anchors.fill: parent
        visible: root.main && opacity > 0 && !root.login.keys
        enabled: root.awake
        opacity: root.awake ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Row {
            x: root.margin
            y: root.height - 78
            spacing: 10
            TextButton {
                visible: root.login.sessions.length > 1
                height: 46
                radius: 23
                idle: Qt.alpha(Theme.panel, 0.74)
                text: root.login.session.name
                onClicked: root.login.nextSession()
            }
            LockChip {
                visible: (root.login.info.keyboard ?? "") !== ""
                icon: "key"
                text: root.login.info.keyboard ?? ""
            }
            LockChip {
                visible: UPower.displayDevice?.isLaptopBattery ?? false
                icon: UPower.onBattery ? "bat" : "plug"
                text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"
            }
        }
        Row {
            x: root.width - root.margin - width
            y: root.height - 78
            spacing: 10
            IconButton {
                visible: root.login.videos.length > 1
                width: 46
                height: 46
                radius: 23
                idle: Qt.alpha(Theme.panel, 0.74)
                icon: "fwd"
                onClicked: root.login.nextVideo()
            }
            IconButton {
                width: 46
                height: 46
                radius: 23
                idle: Qt.alpha(Theme.panel, 0.74)
                icon: "keys"
                onClicked: {
                    root.login.wake();
                    root.login.keys = true;
                }
            }
            PowerButtons { dry: root.login.preview }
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

    // Logging in: a black circle closes on the centre of the screen. It is one
    // ring with a very wide edge, so only its opening has to shrink.
    Rectangle {
        id: iris
        readonly property real reach: Math.ceil(Math.sqrt(root.width * root.width + root.height * root.height) / 2) + 2
        property real opening: root.login.opening ? 0 : reach
        Behavior on opening { NumberAnimation { duration: 680; easing.type: Easing.InOutCubic } }
        anchors.centerIn: parent
        visible: root.login.opening
        width: (opening + reach) * 2
        height: width
        radius: width / 2
        color: "transparent"
        border.width: reach
        border.color: "#000000"
    }
}
