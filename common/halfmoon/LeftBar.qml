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
            icon: "spark"
            active: root.chatting
            onClicked: Ui.toggleAssistant(root.screenName)
            Rectangle {
                x: parent.width - 10
                y: 4
                width: 8
                height: 8
                radius: 4
                visible: Ollama.unread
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
