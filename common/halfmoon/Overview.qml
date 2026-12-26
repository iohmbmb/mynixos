import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// All workspaces of one screen with their windows, small. Click a window to go
// to it, drag it to another workspace, or close it.
PanelWindow {
    id: win

    readonly property string name: Ui.overview
    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === name) ?? null
    readonly property var facts: monitor?.lastIpcObject ?? null
    readonly property var ids: Spaces.of(name)
    readonly property int count: ids.length
    readonly property int active: monitor?.activeWorkspace?.id ?? ids[0]
    // The screen as your windows see it, whichever way it is turned.
    readonly property bool sideways: (facts?.transform ?? 0) % 2 === 1
    readonly property real wide: (sideways ? facts?.height : facts?.width) / (facts?.scale ?? 1) || width
    readonly property real tall: (sideways ? facts?.width : facts?.height) / (facts?.scale ?? 1) || height
    readonly property int columns: width > height ? Math.ceil(count / 2) : 2
    readonly property int rows: Math.ceil(count / columns)
    readonly property real k: Math.min((width - 80 - (columns - 1) * 18) / columns / wide, (height - 130 - (rows - 1) * 44) / rows / tall)
    readonly property var windows: Hyprland.toplevels.values.filter(w => w.lastIpcObject?.size && w.workspace && ids.includes(w.workspace.id))

    screen: Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.alpha(Theme.deep, 0.92)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "halfmoon-overview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function leave() { Ui.overview = ""; }
    function go(id) {
        // Leaving empties the name.
        const on = name;
        leave();
        Hypr.show(id, on);
    }
    Component.onCompleted: {
        Hyprland.refreshMonitors();
        Hyprland.refreshToplevels();
        keys.forceActiveFocus();
    }
    // Geometry follows a moment after a window has been moved or closed.
    Timer {
        id: again
        interval: 250
        onTriggered: Hyprland.refreshToplevels()
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const n = event.key - Qt.Key_0;
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Return)
                win.leave();
            else if (n >= 1 && n <= 9 && (win.ids.includes(n) || n <= win.count))
                win.go(win.ids.includes(n) ? n : win.ids[n - 1]);
            else if (event.key === Qt.Key_Right || event.key === Qt.Key_Left)
                win.go(win.ids[Math.max(0, Math.min(win.count - 1, win.ids.indexOf(win.active) + (event.key === Qt.Key_Right ? 1 : -1)))]);
        }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: win.leave() }

        Grid {
            id: grid
            anchors.centerIn: parent
            columns: win.columns
            columnSpacing: 18
            rowSpacing: 18
            Repeater {
                model: win.count
                Column {
                    id: cell
                    required property int index
                    readonly property int workspace: win.ids[index] ?? 0
                    spacing: 4
                    Label { height: 22; text: "Workspace " + cell.workspace; font.pixelSize: Theme.px(13); font.weight: Font.DemiBold; color: cell.workspace === win.active ? Theme.accent : Theme.dim }
                    Rectangle {
                        id: tile
                        width: win.wide * win.k
                        height: win.tall * win.k
                        radius: 14
                        color: Theme.panel
                        border.width: stage.target === cell.workspace ? 3 : cell.workspace === win.active ? 2 : 0
                        border.color: Theme.accent
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: win.go(cell.workspace) }
                    }
                }
            }
        }
        // Windows float over the grid, so one can be carried anywhere.
        Item {
            id: stage
            property int target: 0
            x: grid.x
            y: grid.y
            width: grid.width
            height: grid.height
            readonly property real stepX: win.wide * win.k + 18
            readonly property real stepY: win.tall * win.k + 26 + 18
            function under(x, y) {
                const c = Math.floor(x / stepX), r = Math.floor(y / stepY);
                const i = r * win.columns + c;
                return x >= 0 && y >= 0 && c < win.columns && i < win.count ? win.ids[i] : 0;
            }
            Repeater {
                model: win.windows
                Rectangle {
                    id: small
                    required property var modelData
                    readonly property var at: modelData.lastIpcObject.at
                    readonly property var size: modelData.lastIpcObject.size
                    readonly property int spot: Math.max(0, win.ids.indexOf(modelData.workspace?.id ?? 0))
                    readonly property real homeX: spot % win.columns * stage.stepX + Math.max(0, at[0] - (win.facts?.x ?? 0)) * win.k
                    readonly property real homeY: Math.floor(spot / win.columns) * stage.stepY + 26 + Math.max(0, at[1] - (win.facts?.y ?? 0)) * win.k
                    x: homeX
                    y: homeY
                    z: carry.active ? 10 : modelData.lastIpcObject.floating ? 2 : 1
                    width: Math.max(24, size[0] * win.k - 4)
                    height: Math.max(20, size[1] * win.k - 4)
                    radius: 8
                    clip: true
                    color: Theme.raised
                    opacity: carry.active ? 0.85 : 1
                    border.width: point.hovered ? 2 : 0
                    border.color: Theme.accent
                    Image {
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        sourceSize.width: 64
                        sourceSize.height: 64
                        source: Quickshell.iconPath(small.modelData.wayland?.appId ?? "", true)
                    }
                    ScreencopyView {
                        anchors.fill: parent
                        anchors.margins: 2
                        captureSource: small.modelData.wayland ?? null
                        live: true
                        visible: hasContent
                    }
                    HoverHandler { id: point }
                    TapHandler {
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: {
                            const w = small.modelData;
                            win.go(w.workspace.id);
                            w.wayland?.activate();
                        }
                    }
                    DragHandler {
                        id: carry
                        onCentroidChanged: if (active) stage.target = stage.under(small.x + small.width / 2, small.y + small.height / 2)
                        onActiveChanged: {
                            if (active)
                                return;
                            const to = stage.target;
                            stage.target = 0;
                            if (to > 0 && to !== small.modelData.workspace.id) {
                                Hypr.carry(small.modelData.address, to);
                                again.restart();
                            }
                            small.x = Qt.binding(() => small.homeX);
                            small.y = Qt.binding(() => small.homeY);
                        }
                    }
                    IconButton {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 5
                        width: 28
                        height: 28
                        visible: small.width > 60 && (point.hovered || Touch.tablet)
                        idle: Theme.panel
                        icon: "x"
                        iconSize: 12
                        onClicked: {
                            small.modelData.wayland?.close();
                            again.restart();
                        }
                    }
                }
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 40
            text: "Drag a window to move it. A number goes to that workspace."
            color: Theme.dim
        }
    }
}
