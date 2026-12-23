import QtQuick
import Quickshell.Hyprland

Item {
    id: root

    property string screenName: ""
    readonly property int slot: 22
    readonly property int count: Ui.workspaceCount()
    readonly property int first: Ui.firstWorkspace(screenName)
    readonly property int active: Hyprland.monitors.values.find(m => m.name === screenName)?.activeWorkspace?.id ?? first
    // If you go past the last dot, the row moves on to the next group.
    readonly property int base: active >= first && active < first + count ? first
        : active > 0 ? Math.floor((active - 1) / count) * count + 1 : first
    readonly property int index: Math.max(0, active - base)

    property int previous: 0
    property bool forward: true
    property real leftEdge: 0
    property real rightEdge: slot

    implicitWidth: slot * count
    implicitHeight: Theme.pillHeight

    function move() {
        forward = index >= previous;
        previous = index;
        leftEdge = index * slot;
        rightEdge = (index + 1) * slot;
    }
    onIndexChanged: move()
    Component.onCompleted: move()

    // The front edge is fast and the back edge catches up, so it stretches.
    Behavior on leftEdge { Spring { duration: root.forward ? 300 : 120 } }
    Behavior on rightEdge { Spring { duration: root.forward ? 120 : 300 } }

    Rectangle {
        x: root.leftEdge + 1
        y: 12
        width: Math.max(8, root.rightEdge - root.leftEdge - 2)
        height: 11
        radius: 5.5
        color: Theme.text
    }
    Repeater {
        model: root.count
        Item {
            id: dot
            required property int index
            readonly property int workspace: root.base + index
            readonly property var found: Hyprland.workspaces.values.find(w => w.id === workspace) ?? null

            x: index * root.slot
            width: root.slot
            height: root.height

            Rectangle {
                anchors.centerIn: parent
                visible: dot.workspace !== root.active
                width: 7
                height: 7
                radius: 3.5
                color: dot.found?.urgent ? Theme.warn : dot.found ? Theme.text : Theme.off
                scale: hover.hovered ? 1.5 : 1
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
            }
            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler { onTapped: Hypr.show(dot.workspace, root.screenName) }
        }
    }
    Scroll {
        onStep: direction => {
            const next = root.active - direction;
            if (next >= root.first && next < root.first + root.count)
                Hypr.show(next, root.screenName);
        }
    }
}
