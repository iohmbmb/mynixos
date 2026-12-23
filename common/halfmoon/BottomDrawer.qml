import QtQuick

// The launcher and the wallpaper switcher rise from the bottom of the screen.
Item {
    id: root
    property string panel: ""
    property real limit: 1160
    property string shown: "launcher"
    readonly property bool open: panel === "launcher" || panel === "wallpaper"
    readonly property bool walls: shown === "wallpaper"

    // "open" may not have caught up yet at this point, so it is not used here.
    onPanelChanged: if (panel === "launcher" || panel === "wallpaper") shown = panel

    width: walls ? Math.min(1160, limit) : 660
    height: walls ? 322 : launcher.implicitHeight
    property real rise: open ? 1 : 0
    y: parent.height + 30 - (height + 30 + Touch.room) * rise
    visible: rise > 0.01
    Behavior on rise { Spring { duration: 380 } }
    Behavior on width { enabled: root.open; Spring { duration: 340 } }
    Behavior on height { enabled: root.open; Spring { duration: 260 } }

    Corner {
        at: "bottomRight"
        x: -width
        y: root.height - height
    }
    Corner {
        at: "bottomLeft"
        x: root.width
        y: root.height - height
    }
    Rectangle {
        width: parent.width
        // The extra part hides the overshoot at the end of the movement.
        height: parent.height + 40
        clip: true
        color: Theme.panel
        topLeftRadius: 28
        topRightRadius: 28

        Launcher {
            id: launcher
            anchors.horizontalCenter: parent.horizontalCenter
            open: root.panel === "launcher"
            live: !root.walls && (root.open || root.visible)
            opacity: root.walls ? 0 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
        WallpaperPicker {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(1160, root.limit)
            open: root.panel === "wallpaper"
            opacity: root.walls ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
    }
}
