import QtQuick
import "lib/news.js" as Paper

// A few lines of a story under their heading. A hard word shows what it means.
Column {
    id: root
    property string title: ""
    property string body: ""
    property var words: []
    property int open: -1

    visible: body !== ""
    spacing: 4
    Heading { text: root.title }
    Label {
        width: parent.width
        wrapMode: Text.Wrap
        lineHeight: 1.3
        font.pixelSize: Theme.px(15.5)
        font.weight: Font.Normal
        textFormat: Text.StyledText
        linkColor: Theme.accent
        text: Paper.linked(root.body, root.words)
        onLinkActivated: link => root.open = root.open === Number(link) ? -1 : Number(link)
        HoverHandler { cursorShape: parent.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor }
    }
    Rectangle {
        visible: root.open >= 0
        width: parent.width
        height: meaning.implicitHeight + 24
        radius: 12
        color: Theme.deep
        Column {
            id: meaning
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 3
            Label { width: parent.width; wrapMode: Text.Wrap; text: root.words[root.open]?.meaning ?? "" }
            Label { font.pixelSize: Theme.px(12); color: Theme.dim; text: "Explained by the model, not by the papers" }
        }
    }
}
