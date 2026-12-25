import QtQuick

// One line of the chat: what you said, what it answered, what it did, what it
// wants to do, a file you gave it, or the part of the screen it looked at.
Item {
    id: root
    required property int index
    required property bool mine
    required property string body
    required property string kind
    required property string reply
    readonly property bool answer: kind === "text" && !mine
    // The mascot sits on this one, with its feet over the edge.
    property bool seated: false
    readonly property real room: rider.item ? rider.item.cell * 26 : 0

    property real wide: 380            // how much room it has
    width: wide
    height: inner.height + room

    Item {
        id: inner
        y: root.room
        width: parent.width
        height: root.kind === "text" ? bubble.height + (root.answer && root.body !== "" ? 34 : 0) : root.kind === "ask" ? card.height : root.kind === "picture" ? frame.height : root.kind === "file" ? 36 : root.kind === "links" ? sources.implicitHeight : root.kind === "write" ? sheet.height : 24

        Rectangle {
            id: bubble
            visible: root.kind === "text"
            x: root.mine ? root.width - width : 0
            width: Math.min(root.wide - (root.mine ? 60 : 40), words.implicitWidth + 30)
            height: words.implicitHeight + 22
            radius: 16
            bottomRightRadius: root.mine ? 5 : 16
            bottomLeftRadius: root.mine ? 16 : 5
            color: root.mine ? Theme.raised : Theme.deep
            TextEdit {
                id: words
                x: 15
                y: 11
                width: root.wide - (root.mine ? 60 : 40) - 30
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                textFormat: root.mine ? TextEdit.PlainText : TextEdit.MarkdownText
                // Pictures in an answer are never loaded, since they could come from anywhere.
                text: root.body === "" ? (Ollama.thinking ? "Thinking it over..." : !Ollama.cloud && Ollama.loaded?.slow ? "Reading. This model runs on the processor, so give it a moment..." : "Thinking...") : root.mine ? root.body : root.body.replace(/!\[/g, "[").replace(/<(?=\s*img)/gi, "&lt;")
                color: root.body !== "" ? Theme.text : Theme.dim
                selectionColor: Theme.accent
                selectedTextColor: Theme.ink
                font.family: Config.font
                font.pixelSize: Theme.px(14)
            }
        }
        NamedButton {
            visible: root.answer && root.body !== ""
            y: bubble.height + 2
            height: 30
            size: 13
            idle: "transparent"
            tone: Theme.dim
            icon: "clip"
            text: copied.running ? "Copied" : "Copy"
            onClicked: {
                Tools.copy(root.body);
                copied.restart();
            }
            Timer { id: copied; interval: 1500 }
        }

        // A file you dropped.
        Rectangle {
            visible: root.kind === "file"
            x: root.width - width
            width: Math.min(300, fileName.implicitWidth + 50)
            height: 36
            radius: 11
            color: Theme.deep
            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "note"; size: 15; color: Theme.accent }
            Label { id: fileName; x: 36; width: parent.width - 48; height: parent.height; font.pixelSize: Theme.px(13); text: root.body; elide: Text.ElideMiddle }
        }

        // Something it did.
        Icon {
            visible: root.kind === "action"
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            name: root.reply === "failed" ? "x" : "bolt"
            size: 15
            color: root.reply === "failed" ? Theme.warn : Theme.accent
        }
        Label {
            visible: root.kind === "action"
            x: 28
            width: parent.width - 36
            height: 24
            text: root.body + (root.reply === "failed" ? " (did not work)" : "")
            color: Theme.dim
            elide: Text.ElideRight
        }

        // The web pages behind an answer. A click opens them in your browser.
        Column {
            id: sources
            visible: root.kind === "links"
            width: 340
            spacing: 4
            Label { height: 22; font.pixelSize: Theme.px(13); text: "From the web"; color: Theme.dim }
            Repeater {
                model: root.kind === "links" ? JSON.parse(root.body) : []
                Press {
                    id: link
                    required property var modelData
                    width: 340
                    height: 34
                    radius: 11
                    idle: Theme.deep
                    onClicked: if (/^https?:\/\//i.test(modelData.url)) Qt.openUrlExternally(modelData.url)
                    Label { x: 12; width: parent.width - where.width - 34; height: parent.height; font.pixelSize: Theme.px(13); text: link.modelData.title; elide: Text.ElideRight }
                    Label { id: where; anchors.right: parent.right; anchors.rightMargin: 12; width: Math.min(130, implicitWidth); height: parent.height; font.pixelSize: Theme.px(12); text: Web.site(link.modelData.url); color: Theme.dim; elide: Text.ElideRight }
                }
            }
        }

        // The part of the screen it looked at. It is not kept in saved chats.
        Rectangle {
            id: frame
            readonly property bool there: root.kind === "picture" && root.body !== ""
            visible: root.kind === "picture"
            x: root.width - width
            width: there ? 266 : 190
            height: there && shot.status === Image.Ready ? Math.min(220, shot.implicitHeight * 250 / Math.max(1, shot.implicitWidth)) + 16 : 44
            radius: 16
            color: Theme.deep
            border.width: there ? 2 : 1
            border.color: there ? Theme.accent : Theme.raised
            Image {
                id: shot
                anchors.fill: parent
                anchors.margins: 8
                source: frame.there ? "file://" + root.body : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                sourceSize.width: 500
            }
            Label {
                anchors.centerIn: parent
                visible: !frame.there
                font.pixelSize: Theme.px(13)
                text: "Picture, not kept"
                color: Theme.dim
            }
        }

        // A file it wants to write. You see all of it before you decide.
        Rectangle {
            id: sheet
            readonly property var file: root.kind === "write" ? JSON.parse(root.body) : ({ path: "", how: "new", size: 0, text: "", outside: false })
            readonly property bool open: root.reply === "" && Ollama.pending !== null
            visible: root.kind === "write"
            width: 380
            height: about.implicitHeight + 28
            radius: 16
            color: Theme.deep
            border.width: open ? 2 : 1
            border.color: open ? Theme.accent : Theme.raised
            Column {
                id: about
                x: 16
                y: 14
                width: 348
                spacing: 8
                Label {
                    width: parent.width
                    font.pixelSize: Theme.px(15)
                    font.weight: Font.Bold
                    text: ({ new: "Write this file?", add: "Add this to the end of the file?", replace: "Replace the file with this?" })[sheet.file.how] ?? ""
                }
                Label { width: parent.width; mono: true; font.pixelSize: Theme.px(13); wrapMode: Text.WrapAnywhere; text: sheet.file.path; color: Theme.accent }
                Label {
                    width: parent.width
                    visible: sheet.open && sheet.file.outside
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.px(13)
                    text: "This chat holds text from web pages, files or other places. Read it before you say yes."
                    color: Theme.warn
                }
                Rectangle {
                    width: parent.width
                    height: Math.min(sheet.open ? 240 : 90, whole.implicitHeight + 20)
                    radius: 10
                    color: Theme.panel
                    Flickable {
                        anchors.fill: parent
                        anchors.margins: 10
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentWidth: width
                        contentHeight: whole.implicitHeight
                        Label { id: whole; width: parent.width; mono: true; font.pixelSize: Theme.px(12); wrapMode: Text.WrapAnywhere; text: sheet.file.text }
                    }
                }
                Label {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: Theme.px(13)
                    text: sheet.open ? sheet.file.text.split("\n").length + " lines. Scroll to read all of it." + (sheet.file.how === "replace" ? " The old version is kept beside it." : "")
                        : root.reply === "yes" ? "You said yes." : root.reply === "failed" ? "You said yes, but it did not work." : "You said no. Nothing was written."
                    color: Theme.dim
                }
                Row {
                    visible: sheet.open
                    spacing: 8
                    TextButton { width: 170; height: 38; active: true; text: "Yes"; onClicked: Ollama.decide(true) }
                    TextButton { width: 170; height: 38; text: "No"; onClicked: Ollama.decide(false) }
                }
            }
        }

        // Something it wants to do, and needs your yes for.
        Rectangle {
            id: card
            readonly property bool open: root.reply === "" && Ollama.pending !== null
            visible: root.kind === "ask"
            width: 330
            height: open ? what.implicitHeight + 98 : what.implicitHeight + 50
            radius: 16
            color: Theme.deep
            border.width: open ? 2 : 1
            border.color: open ? Theme.accent : Theme.raised
            Label {
                id: what
                x: 16
                y: 14
                width: 298
                wrapMode: Text.Wrap
                font.pixelSize: Theme.px(15)
                font.weight: Font.Bold
                text: root.body + "?"
            }
            Label {
                x: 16
                y: what.implicitHeight + 17
                font.pixelSize: Theme.px(13)
                text: card.open ? "Nothing happens until you answer." : root.reply === "yes" ? "You said yes." : root.reply === "failed" ? "You said yes, but it did not work." : "You said no. Nothing was done."
                color: Theme.dim
            }
            Row {
                visible: card.open
                x: 16
                y: what.implicitHeight + 44
                spacing: 8
                TextButton { width: 145; height: 38; active: true; text: "Yes"; onClicked: Ollama.decide(true) }
                TextButton { width: 145; height: 38; text: "No"; onClicked: Ollama.decide(false) }
            }
        }
    }

    Loader {
        id: rider
        x: 14
        active: root.seated
        sourceComponent: Mascot {
            pose: "sit"
            TapHandler { onTapped: Ollama.cheer() }
            // It hops up when it moves to a new answer.
            transform: Translate { id: hop }
            NumberAnimation { target: hop; property: "y"; running: true; from: 14; to: 0; duration: 260; easing.type: Easing.OutBack }
        }
    }
}
