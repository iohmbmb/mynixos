import QtQuick

Row {
    id: root
    property string screenName: ""
    property string panel: ""
    property bool chatting: false

    spacing: 10

    Pill {
        BarButton {
            icon: "apps"
            active: root.panel === "launcher"
            onClicked: Ui.toggle("launcher", root.screenName)
        }
        BarButton {
            implicitWidth: alive ? 42 : 30
            readonly property bool alive: Settings.mascot !== "none"
            icon: alive ? "" : "spark"
            // Nival is pale, so the pale button would hide it.
            active: root.chatting && !alive
            idle: root.chatting ? Theme.raised : "transparent"
            Mascot { anchors.centerIn: parent; visible: parent.alive; pose: "mini"; size: 36; still: true }
            // Carrying a file over the star opens the panel, to drop it inside.
            DropArea {
                anchors.fill: parent
                onEntered: {
                    if (Ui.assistant)
                        return;
                    Ui.carrying = true;
                    Ui.toggleAssistant(root.screenName);
                    Ui.carrying = false;
                }
            }
            onClicked: Ui.toggleAssistant(root.screenName)
            Rectangle {
                x: parent.width - 10
                y: 4
                width: 8
                height: 8
                radius: 4
                visible: Ollama.unread && Settings.mascot === "none"
                color: Theme.warn
            }
        }
    }
    Pill {
        padding: 8
        Workspaces {
            anchors.verticalCenter: parent.verticalCenter
            screenName: root.screenName
        }
        BarButton {
            icon: "down"
            active: root.panel === "workspaces"
            onClicked: Ui.toggle("workspaces", root.screenName)
        }
    }
    Pill {
        BarButton {
            icon: Weather.icon
            text: Weather.temperature
            active: root.panel === "weather"
            onClicked: Ui.toggle("weather", root.screenName)
        }
    }
}
