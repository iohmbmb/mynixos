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
    Item {
        visible: Pal.there
        x: pal.x + pal.width - 5 * pal.cell
        y: pal.y + pal.height - 14 * pal.cell
        Repeater {
            model: [["#F4F1E6", 0, 0, 16, 12], ["#C9C4B2", 0, 12, 16, 1], ["#2B2F3A", 2, 2, 12, 2], ["#8E8A7C", 2, 6, 5, 4], ["#8E8A7C", 9, 6, 5, 1], ["#8E8A7C", 9, 8, 5, 1], ["#8E8A7C", 9, 10, 4, 1]]
            Rectangle {
                required property var modelData
                x: modelData[1] * pal.cell
                y: modelData[2] * pal.cell
                width: modelData[3] * pal.cell
                height: modelData[4] * pal.cell
                antialiasing: false
                color: modelData[0]
            }
        }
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
