import QtQuick
import Quickshell
import Quickshell.Wayland

// An invisible strip that keeps windows clear of the bar, and of the
// assistant when it is docked. It never takes a click.
PanelWindow {
    id: strip

    required property var modelData
    property string side: "top"
    readonly property bool docked: Settings.docked && Ui.assistant && Ui.assistantScreen === modelData.name

    screen: modelData
    visible: side === "top" || docked
    anchors {
        top: true
        left: true
        right: strip.side === "top"
        bottom: strip.side === "left"
    }
    implicitWidth: 1
    implicitHeight: 1
    exclusiveZone: side === "top" ? Theme.reserved : 428
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "halfmoon-reserve"
}
