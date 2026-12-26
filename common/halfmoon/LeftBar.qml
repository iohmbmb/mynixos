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
    // Today's paper, and how many stories are left
    Pill {
        visible: News.on || News.stories.length > 0
        BarButton {
            icon: "news"
            text: News.left > 0 ? String(News.left) : ""
            active: Ui.newsWindow
            onClicked: Ui.newsWindow ? Ui.newsWindow = false : News.open()
        }
    }
}
