import QtQuick
import Quickshell

// The clock. It opens into the calendar when you hover it, and turns into a
// level display or a notification for a moment when there is something to show.
Item {
    id: root

    property bool compact: false
    property bool main: true
    property bool pinned: false
    property bool hovering: false
    readonly property bool open: pinned || hovering || typing
    readonly property bool typing: calendar.typing
    function leave() { calendar.leave(); }
    readonly property bool level: Ui.osd !== "" && !open
    readonly property var toast: main && !open && !level ? Notifs.toast : null
    readonly property string mode: open ? "calendar" : level ? "level" : toast ? "toast" : "clock"

    width: ({ calendar: compact ? 340 : 640, level: 300, toast: compact ? 400 : 460, clock: 178 })[mode]
    height: open ? 48 + calendar.implicitHeight + 16 : toast ? Math.max(64, words.implicitHeight + 24 + (choices.visible ? 44 : 0)) : Theme.barBottom
    Behavior on width { Spring { duration: 340 } }
    Behavior on height { Spring { duration: 340 } }

    onOpenChanged: if (!open) calendar.reset()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // Notifications wait while you read one, or look at the calendar.
    readonly property bool reading: main && (open || pointer.hovered)
    onReadingChanged: Notifs.held = reading

    HoverHandler {
        id: pointer
        onHoveredChanged: {
            if (hovered) {
                closing.stop();
                if (!root.toast)
                    root.hovering = true;
            } else {
                closing.restart();
            }
        }
    }
    Timer {
        id: closing
        interval: 120
        onTriggered: root.hovering = false
    }

    Corner {
        x: -width
        at: "topRight"
        size: 10
        color: Theme.pill
    }
    Corner {
        x: root.width
        at: "topLeft"
        size: 10
        color: Theme.pill
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.pill
        clip: true
        bottomLeftRadius: root.open || root.toast ? 26 : height
        bottomRightRadius: bottomLeftRadius

        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            enabled: root.toast !== null
            onTapped: {
                if (root.toast)
                    Notifs.open(root.toast);
            }
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 178
            height: Theme.barBottom
            opacity: root.mode === "clock" || root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 100 } }
            Label {
                anchors.centerIn: parent
                mono: true
                font.pixelSize: Theme.px(17)
                text: Qt.formatDateTime(clock.date, Config.clock24 ? "HH:mm" : "hh:mm AP")
            }
            // Click to keep the calendar open, click again to let go.
            TapHandler {
                enabled: root.mode !== "toast"
                onTapped: root.pinned = !root.pinned
            }
        }

        // Level display
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 228
            height: Theme.barBottom
            opacity: root.level ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 100 } }
            readonly property var reading: ({
                sound: [Audio.soundMuted ? "soundOff" : "sound", Audio.soundMuted ? 0 : Audio.sound],
                mic: [Audio.micMuted ? "micOff" : "mic", Audio.micMuted ? 0 : Audio.mic],
                light: ["light", Brightness.level]
            })[Ui.osd] ?? ["sound", 0]
            Icon {
                id: levelIcon
                anchors.verticalCenter: parent.verticalCenter
                name: parent.reading[0]
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: 28
                width: 150
                height: 8
                radius: 4
                color: Theme.deep
                Rectangle {
                    width: parent.width * Math.min(1, parent.parent.reading[1])
                    height: 8
                    radius: 4
                    color: Theme.accent
                    Behavior on width { Spring { duration: 160 } }
                }
            }
            Label {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                mono: true
                text: Math.round(parent.reading[1] * 100) + "%"
            }
        }

        // Notification
        Item {
            id: message
            readonly property var now: root.toast
            anchors.fill: parent
            opacity: root.toast ? 1 : 0
            visible: opacity > 0
            enabled: root.toast !== null
            Behavior on opacity { NumberAnimation { duration: 140 } }
            NoteArt {
                x: 22
                y: 14
                note: message.now
            }
            Column {
                id: words
                x: 72
                y: 12
                width: parent.width - 122
                spacing: 2
                Label {
                    width: parent.width
                    text: message.now ? Notifs.plain(message.now.summary) || message.now.appName : ""
                    font.weight: Font.Bold
                    color: message.now && Notifs.urgent(message.now) ? Theme.warn : Theme.text
                    elide: Text.ElideRight
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    text: message.now ? Notifs.plain(message.now.body) : ""
                    font.pixelSize: Theme.px(13)
                    color: Theme.dim
                    wrapMode: Text.Wrap
                    maximumLineCount: message.now?.small ? 1 : 3
                    elide: Text.ElideRight
                }
            }
            IconButton {
                anchors.right: parent.right
                anchors.rightMargin: 14
                y: 15
                icon: "x"
                iconSize: 13
                onClicked: if (message.now) Notifs.close(message.now)
            }
            // How many come after this one
            Label {
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                visible: Notifs.waiting.length > 1 && choices.visible
                text: "+" + (Notifs.waiting.length - 1)
                font.pixelSize: Theme.px(12)
                color: Theme.dim
            }
            Row {
                id: choices
                x: 72
                y: words.y + words.implicitHeight + 10
                spacing: 6
                visible: actions.count > 0
                Repeater {
                    id: actions
                    model: Notifs.buttons(message.now)
                    TextButton {
                        required property var modelData
                        height: 32
                        size: 13
                        width: Math.min(implicitWidth, 150)
                        clip: true
                        text: modelData.text
                        onClicked: Notifs.press(message.now, modelData)
                    }
                }
            }
        }

        MoonCalendar {
            id: calendar
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.compact ? 292 : 592
            compact: root.compact
            most: (root.parent ? root.parent.height : 1000) - 100
            today: clock.date
            enabled: root.open
            opacity: root.open ? 1 : 0
            visible: opacity > 0
            y: root.open ? 48 : 36
            Behavior on opacity { NumberAnimation { duration: root.open ? 160 : 90 } }
            Behavior on y { Spring { duration: 300 } }
        }
    }
}
