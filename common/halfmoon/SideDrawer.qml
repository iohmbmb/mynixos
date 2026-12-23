import QtQuick

// A panel that slides out of the left or right edge of the screen.
Item {
    id: root

    property string edge: "right"
    property string current: ""
    property var panels: ({})
    property string shown: ""
    readonly property bool open: panels[current] !== undefined
    readonly property bool onLeft: edge === "left"
    readonly property real innerWidth: (loader.item?.width ?? 0) + 32
    readonly property real innerHeight: (loader.item?.implicitHeight ?? 0) + 32

    // "open" may not have caught up yet at this point, so it is not used here.
    onCurrentChanged: if (panels[current] !== undefined) shown = current

    x: onLeft ? 0 : parent.width - width
    y: 66
    width: open ? innerWidth : 0
    height: innerHeight
    visible: width > 0.5
    Behavior on width { Spring {} }
    Behavior on height { enabled: root.width > 1; Spring {} }

    Corner {
        at: root.onLeft ? "bottomLeft" : "bottomRight"
        x: root.onLeft ? 0 : root.width - width
        y: -height
        size: Math.min(20, root.width)
    }
    Corner {
        at: root.onLeft ? "topLeft" : "topRight"
        x: root.onLeft ? 0 : root.width - width
        y: root.height
        size: Math.min(20, root.width)
    }
    Rectangle {
        anchors.fill: parent
        clip: true
        color: Theme.panel
        topLeftRadius: root.onLeft ? 0 : 26
        bottomLeftRadius: root.onLeft ? 0 : 26
        topRightRadius: root.onLeft ? 26 : 0
        bottomRightRadius: root.onLeft ? 26 : 0

        // Keeps clicks on empty parts of the panel from closing it.
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds }

        Loader {
            id: loader
            x: root.onLeft ? root.width - root.innerWidth + 16 : 16
            y: 16
            active: root.open || root.visible
            sourceComponent: root.panels[root.shown] ?? null
            onLoaded: arrive.restart()
            NumberAnimation {
                id: arrive
                target: loader
                property: "opacity"
                from: 0
                to: 1
                duration: 200
            }
        }
    }
}
