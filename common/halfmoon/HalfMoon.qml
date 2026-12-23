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
    readonly property bool open: pinned || hovering
    readonly property bool level: Ui.osd !== "" && !open
    readonly property var toast: main && !open && !level ? Notifs.toast : null
    readonly property string mode: open ? "calendar" : level ? "level" : toast ? "toast" : "clock"

    width: ({ calendar: compact ? 340 : 640, level: 300, toast: 440, clock: 178 })[mode]
    height: open ? 48 + calendar.implicitHeight + 16 : toast ? 64 : Theme.barBottom
    Behavior on width { Spring { duration: 340 } }
    Behavior on height { Spring { duration: 340 } }

    onOpenChanged: if (!open) calendar.reset()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    HoverHandler {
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
            anchors.horizontalCenter: parent.horizontalCenter
            width: 380
            height: 64
            opacity: root.toast ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            Icon {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                name: Notifs.toast?.icon || "bell"
                size: 20
                color: Theme.accent
            }
            Label {
                x: 40
                y: 11
                width: 330
                text: Notifs.toast ? Notifs.plain(Notifs.toast.summary) : ""
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Label {
                x: 40
                y: 32
                width: 330
                text: Notifs.toast ? Notifs.plain(Notifs.toast.body) : ""
                font.pixelSize: Theme.px(13)
                color: Theme.dim
                elide: Text.ElideRight
            }
        }

        MoonCalendar {
            id: calendar
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.compact ? 292 : 592
            compact: root.compact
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
