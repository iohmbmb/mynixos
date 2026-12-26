import QtQuick
import Quickshell

// The daily paper: one story at a time, and then it is over.
FloatingWindow {
    id: win
    title: "Halfmoon News"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(640, 380)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.newsWindow = false
    onClosed: Ui.newsWindow = false

    property int at: 0
    property bool own: News.day === ""
    readonly property var stories: News.stories
    readonly property var story: stories[at] ?? null
    onStoriesChanged: {
        at = 0;
        own = stories.length === 0;
    }
    function go(to) {
        own = false;
        at = Math.max(0, Math.min(stories.length, to));
        page.contentY = 0;
        keys.forceActiveFocus();
    }
    function next() {
        if (story)
            News.finish(story);
        go(at + 1);
    }
    Component.onCompleted: at = Math.max(0, stories.findIndex(s => !News.isRead(s)))

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape && win.own && win.stories.length > 0)
                win.own = false;
            else if (event.key === Qt.Key_Escape)
                Ui.newsWindow = false;
            else if (event.key === Qt.Key_Right && !win.own && win.story)
                win.next();
            else if (event.key === Qt.Key_Left && !win.own)
                win.go(win.at - 1);
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
                page.contentY = Math.max(0, Math.min(page.contentHeight - page.height, page.contentY + (event.key === Qt.Key_Down ? 60 : -60)));
            else
                event.accepted = false;
        }

        // The whole paper at a glance
        Rectangle {
            id: side
            width: 270
            height: parent.height
            color: Theme.deep
            NewsMoon { id: moon; x: 20; y: 18; share: News.share }
            Column {
                anchors.verticalCenter: moon.verticalCenter
                x: 128
                Label { font.pixelSize: Theme.px(16); font.weight: Font.Bold; text: News.title }
                Label { font.pixelSize: Theme.px(13); color: Theme.dim; text: win.stories.length === 0 ? "" : win.stories.length - News.left + " of " + win.stories.length + " read" }
            }
            Flickable {
                y: 126
                x: 10
                width: parent.width - 20
                height: parent.height - y - foot.height - 14
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: list.implicitHeight
                Column {
                    id: list
                    width: parent.width
                    spacing: 3
                    Repeater {
                        model: win.stories
                        Press {
                            id: line
                            required property var modelData
                            required property int index
                            readonly property bool now: index === win.at && !win.own
                            readonly property bool old: News.isRead(modelData)
                            width: list.width
                            height: name.implicitHeight + 18
                            idle: now ? Theme.raised : "transparent"
                            onClicked: win.go(index)
                            Rectangle { x: 10; y: 15; width: 8; height: 8; radius: 4; color: line.old ? Theme.raised : Theme.accent }
                            Label { id: name; x: 30; y: 9; width: parent.width - 40; wrapMode: Text.Wrap; font.pixelSize: Theme.px(13); font.weight: line.now ? Font.DemiBold : Font.Medium; color: line.old && !line.now ? Theme.dim : Theme.text; text: line.modelData.title }
                        }
                    }
                }
            }
            Label {
                id: foot
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                x: 20
                width: parent.width - 40
                wrapMode: Text.Wrap
                font.pixelSize: Theme.px(12)
                color: Theme.dim
                text: News.state_ !== "" ? News.state_ : News.by !== "" ? "Written by " + (News.by === "this computer" ? "your own model" : News.by) + ". It can be wrong: the papers are one click away" : ""
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 10
            z: 2
            spacing: 4
            IconButton { icon: "gear"; active: win.own; onClicked: win.own = !win.own }
            IconButton { icon: "x"; iconSize: 15; onClicked: Ui.newsWindow = false }
        }
        Flickable {
            id: page
            anchors.left: side.right
            anchors.right: parent.right
            y: 40
            height: parent.height - y
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: hold.y + hold.height + 28
            Item {
                id: hold
                readonly property var shown: win.own ? paper : win.story ? tale : end
                x: 32
                y: shown === end ? Math.max(20, (page.height - height) / 2 - 30) : 8
                width: Math.min(parent.width - 64, 640)
                height: shown.implicitHeight
                NewsPaper { id: paper; visible: hold.shown === this; width: parent.width }
                NewsStory { id: tale; visible: hold.shown === this; width: parent.width; story: win.story ?? win.stories[0] ?? none; last: win.at === win.stories.length - 1; onNext: win.next() }
                NewsEnd { id: end; visible: hold.shown === this; width: parent.width; onClose: Ui.newsWindow = false; onGo: win.go(win.stories.findIndex(s => !News.isRead(s))) }
            }
        }
    }
    readonly property var none: ({ id: "", title: "", subject: "", now: "", then: "", why: "", differ: "", ask: "", words: [], papers: [], texts: [], again: false, thread: "" })
}
