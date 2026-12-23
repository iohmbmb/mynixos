import QtQuick

// Your own Ollama model, in a drawer on the left.
Item {
    id: root
    property bool open: false

    width: open ? 420 : 0
    visible: width > 0.5
    Behavior on width { Spring { duration: 380 } }
    onOpenChanged: if (open) field.forceActiveFocus()

    function send() {
        Ollama.ask(field.text);
        field.text = "";
    }

    Corner {
        at: "bottomLeft"
        y: -height
        size: Math.min(20, root.width)
    }
    Corner {
        at: "topLeft"
        y: root.height
        size: Math.min(20, root.width)
    }
    Rectangle {
        anchors.fill: parent
        clip: true
        color: Theme.panel
        topRightRadius: 26
        bottomRightRadius: 26

        Item {
            anchors.right: parent.right
            width: 420
            height: parent.height

            Icon { x: 20; y: 18; name: "spark"; size: 20 }
            Heading { x: 52; y: 10; text: "Assistant" }
            Label {
                x: 52
                y: 30
                width: 210
                font.pixelSize: 12
                text: Ollama.status
                color: Theme.dim
                elide: Text.ElideRight
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 12
                y: 11
                spacing: 6
                TextButton {
                    height: 34
                    size: 13
                    active: Settings.docked
                    text: Settings.docked ? "Docked" : "Dock"
                    onClicked: Settings.docked = !Settings.docked
                }
                IconButton {
                    icon: "x"
                    iconSize: 15
                    onClicked: Ui.assistant = false
                }
            }

            Flickable {
                id: list
                // Follows the answer only while you are at the bottom. Scroll
                // up and it stays put, come back down and it follows again.
                property bool follow: true
                readonly property real end: Math.max(0, contentHeight - height)
                x: 16
                y: 64
                width: 388
                height: ideas.y - y - 10
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: thread.implicitHeight
                onContentYChanged: follow = contentY >= end - 20
                onEndChanged: if (follow) contentY = end

                Column {
                    id: thread
                    width: 388
                    spacing: 10
                    Repeater {
                        id: messages
                        model: Ollama.messages
                        // Asking something always brings you to the bottom.
                        onItemAdded: {
                            list.follow = true;
                            list.contentY = list.end;
                        }
                        Item {
                            id: message
                            required property bool mine
                            required property string body
                            width: 388
                            height: bubble.height
                            Rectangle {
                                id: bubble
                                x: message.mine ? 388 - width : 0
                                width: Math.min(330, words.implicitWidth + 28)
                                height: words.implicitHeight + 20
                                radius: 16
                                color: message.mine ? Theme.raised : Theme.deep
                                TextEdit {
                                    id: words
                                    x: 14
                                    y: 10
                                    width: 302
                                    readOnly: true
                                    selectByMouse: true
                                    wrapMode: TextEdit.Wrap
                                    textFormat: message.mine ? TextEdit.PlainText : TextEdit.MarkdownText
                                    text: message.body !== "" ? message.body : "Thinking..."
                                    color: message.body !== "" ? Theme.text : Theme.dim
                                    selectionColor: Theme.accent
                                    selectedTextColor: Theme.ink
                                    font.family: Config.font
                                    font.pixelSize: 14
                                }
                            }
                        }
                    }
                }
            }
            Label {
                anchors.centerIn: list
                visible: messages.count === 0
                text: Ollama.reachable ? "Ask me anything. It stays between you and your model." : "Start Ollama to begin."
                color: Theme.dim
                font.pixelSize: 13
            }

            Row {
                id: ideas
                x: 16
                anchors.bottom: ask.top
                anchors.bottomMargin: 10
                spacing: 6
                TextButton { height: 32; size: 13; text: "Explain what I copied"; onClicked: Ollama.askAboutCopy("Explain this briefly:") }
                TextButton { height: 32; size: 13; text: "Fix it"; onClicked: Ollama.askAboutCopy("Find what is wrong here and show the corrected version:") }
                TextButton { height: 32; size: 13; text: "New chat"; onClicked: Ollama.clear() }
            }
            Rectangle {
                id: ask
                x: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                width: 392
                height: 52
                radius: 14
                color: Theme.deep
                Field {
                    id: field
                    x: 16
                    width: parent.width - 72
                    height: parent.height
                    hint: "Ask your local model"
                    onAccepted: root.send()
                    Keys.onEscapePressed: Ui.assistant = false
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    active: true
                    icon: Ollama.busy ? "stop" : "send"
                    onClicked: Ollama.busy ? Ollama.stop() : root.send()
                }
            }
        }
    }
}
