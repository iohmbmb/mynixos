import QtQuick
import Quickshell.Hyprland

Column {
    id: root
    property string screenName: ""
    width: 468
    spacing: 10

    // Window positions are only known after asking.
    Component.onCompleted: Hyprland.refreshToplevels()

    Heading { text: "Workspaces" }
    Grid {
        columns: 3
        spacing: 10
        Repeater {
            model: Ui.workspaceCount()
            Press {
                id: tile
                required property int index
                readonly property int number: Ui.firstWorkspace(root.screenName) + index
                readonly property var space: Hyprland.workspaces.values.find(w => w.id === number) ?? null
                readonly property var windows: space?.toplevels.values ?? []
                readonly property var monitor: space?.monitor ?? null
                readonly property real wide: Math.max(1, (monitor?.width ?? 1600) / (monitor?.scale ?? 1))
                readonly property real tall: Math.max(1, (monitor?.height ?? 900) / (monitor?.scale ?? 1))

                width: 149
                height: 92
                radius: 12
                idle: Theme.deep
                border.width: space?.active ? 2 : 0
                border.color: Theme.accent
                onClicked: {
                    Hypr.show(number, root.screenName);
                    Ui.close();
                }

                Label {
                    anchors.centerIn: parent
                    visible: tile.windows.length === 0
                    text: tile.number
                    font.pixelSize: Theme.px(15)
                    color: Theme.dim
                }
                Repeater {
                    model: tile.windows
                    Rectangle {
                        id: mini
                        required property var modelData
                        readonly property var at: modelData.lastIpcObject?.at ?? [0, 0]
                        readonly property var size: modelData.lastIpcObject?.size ?? [tile.wide, tile.tall]
                        x: 6 + 137 * Math.max(0, at[0] - (tile.monitor?.x ?? 0)) / tile.wide
                        y: 6 + 80 * Math.max(0, at[1] - (tile.monitor?.y ?? 0)) / tile.tall
                        width: Math.max(8, 137 * size[0] / tile.wide - 1)
                        height: Math.max(8, 80 * size[1] / tile.tall - 1)
                        radius: 6
                        color: Theme.raised
                        Label {
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.width - 6)
                            font.pixelSize: Theme.px(11)
                            text: mini.modelData.lastIpcObject?.class ?? mini.modelData.title
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
