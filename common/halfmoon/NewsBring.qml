import QtQuick
import Quickshell
import Quickshell.Wayland

// Nival brings today's paper. It leaves by itself if you are busy.
PanelWindow {
    id: win
    property string name: ""
    Component.onCompleted: name = Ui.focusedScreen()
    screen: Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
    anchors.bottom: true
    implicitWidth: 540
    implicitHeight: 210
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "halfmoon-news"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: card }

    Mascot {
        id: pal
        visible: Pal.there
        size: 96
        pose: "stand"
        mood: "happy"
        x: 44
        y: parent.height - height - 14
    }
    // The paper itself, in the same pixels
    Newspaper {
        visible: Pal.there
        cell: pal.cell
        x: pal.x + pal.width - 5 * cell
        y: pal.y + pal.height - 14 * cell
    }
    Rectangle {
        id: card
        x: Pal.there ? pal.x + pal.width + 13 * pal.cell : (parent.width - width) / 2
        y: Pal.there ? 26 : 74
        width: words.implicitWidth + 36
        height: words.implicitHeight + 32
        radius: 18
        color: Theme.panel
        Column {
            id: words
            x: 18
            y: 16
            spacing: 10
            Column {
                Label { font.pixelSize: Theme.px(16); font.weight: Font.Bold; text: News.title + "'s paper is here" }
                Label { color: Theme.dim; text: News.stories.length + (News.stories.length === 1 ? " story" : " stories") + ", about " + Math.ceil(News.stories.length * 0.7) + " min" }
            }
            Row {
                spacing: 6
                TextButton { active: true; text: "Read it"; onClicked: News.open() }
                TextButton { idle: "transparent"; text: "Later"; onClicked: News.waiting = false }
            }
        }
    }
}
