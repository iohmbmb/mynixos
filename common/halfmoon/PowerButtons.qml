import QtQuick
import Quickshell

// Restart and shut down. Each asks for a second click.
Row {
    id: power
    property string asking: ""
    property bool dry: false      // in a preview, the buttons do nothing
    spacing: 10
    Repeater {
        model: [{ icon: "restart", action: "reboot" }, { icon: "power", action: "poweroff" }]
        IconButton {
            required property var modelData
            width: 46
            height: 46
            radius: 23
            idle: Qt.alpha(Theme.panel, 0.72)
            icon: modelData.icon
            active: power.asking === modelData.action
            onClicked: {
                if (active && !power.dry)
                    Quickshell.execDetached(["systemctl", modelData.action]);
                else
                    power.asking = modelData.action;
            }
        }
    }
    Timer { running: power.asking !== ""; interval: 4000; onTriggered: power.asking = "" }
}
