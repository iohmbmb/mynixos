import QtQuick

// One story of the paper.
Column {
    id: root
    property var story: ({ id: "", title: "", subject: "", now: "", then: "", why: "", differ: "", ask: "", words: [], papers: [], texts: [], again: false, thread: "" })
    property bool last: false
    property bool showBack: false
    readonly property var answer: News.answers[story.id] ?? null
    signal next()

    onStoryChanged: showBack = News.background === "always" || (News.background === "new" && !story.again)
    spacing: 18

    Column {
        width: parent.width
        spacing: 6
        Row {
            spacing: 8
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 5; color: Theme.accent }
            Label { font.pixelSize: Theme.px(13); text: root.story.subject }
            Label { font.pixelSize: Theme.px(13); color: Theme.dim; visible: News.follows(root.story); text: "You follow this" }
        }
        Label { width: Math.min(parent.width, 470); wrapMode: Text.Wrap; lineHeight: 1.08; font.pixelSize: Theme.px(26); font.weight: Font.Bold; text: root.story.title }
    }
    NewsPart { width: parent.width; title: root.story.raw ? "In the paper's own words" : root.story.again ? "What is new" : "What happened"; body: root.story.now; words: root.story.words }
    NewsPart { width: parent.width; visible: root.showBack && body !== ""; title: "The background"; body: root.story.then; words: root.story.words }
    Press {
        visible: !root.showBack && root.story.then !== ""
        width: shows.implicitWidth + 32
        height: 32
        onClicked: root.showBack = true
        Icon { x: 6; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 12; color: Theme.dim }
        Label { id: shows; x: 26; height: parent.height; color: Theme.dim; text: "Show the background" }
    }
    NewsPart { width: parent.width; title: "Why it matters"; body: root.story.why; words: root.story.words }

    // Where it comes from
    Rectangle {
        width: parent.width
        height: from.implicitHeight + 26
        radius: 14
        color: Theme.deep
        Column {
            id: from
            x: 14
            y: 13
            width: parent.width - 28
            spacing: 9
            Heading { visible: root.story.differ !== ""; text: "Where they differ" }
            Label {
                width: parent.width
                wrapMode: Text.Wrap
                text: root.story.differ !== "" ? root.story.differ : root.story.papers.length > 1 ? "No difference was found between these papers." : "Only one of your papers tells this, so read it with care."
            }
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: root.story.papers
                    TextButton {
                        required property var modelData
                        height: 32
                        size: 13
                        text: modelData.name
                        onClicked: if (/^https?:\/\//i.test(modelData.url)) Qt.openUrlExternally(modelData.url)
                    }
                }
            }
        }
    }
    NewsPart { width: parent.width; visible: root.answer !== null; title: root.answer?.question ?? ""; body: root.answer ? root.answer.text || "Looking it up in these papers..." : "" }

    Item {
        width: parent.width
        height: 40
        Rectangle {
            width: parent.width - side.width - 8
            height: parent.height
            radius: 12
            color: Theme.raised
            Field {
                id: field
                x: 14
                width: parent.width - 54
                height: parent.height
                maximumLength: 300
                hint: root.story.ask !== "" && !root.answer ? root.story.ask : "Ask about this story"
                onAccepted: root.ask()
            }
            IconButton { anchors.right: parent.right; anchors.rightMargin: 3; anchors.verticalCenter: parent.verticalCenter; icon: "send"; iconSize: 15; onClicked: root.ask() }
        }
        Row {
            id: side
            anchors.right: parent.right
            spacing: 6
            TextButton { height: 40; text: News.follows(root.story) ? "Following" : "Follow"; border.width: News.follows(root.story) ? 2 : 0; border.color: Theme.accent; onClicked: News.follow(root.story) }
            TextButton { height: 40; active: true; text: root.last ? "Finish" : "Next"; onClicked: root.next() }
        }
    }
    function ask() {
        News.ask(story, field.text.trim() || (answer ? "" : story.ask));
        field.text = "";
    }
}
