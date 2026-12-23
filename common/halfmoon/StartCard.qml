import QtQuick

// A large button on the assistant's empty chat.
Press {
    id: card
    property string icon: ""
    property string title: ""
    property string note: ""

    width: 388
    height: 68
    radius: 16
    idle: Theme.raised
    Rectangle {
        x: 14
        y: 14
        width: 40
        height: 40
        radius: 12
        color: Theme.deep
        Icon { anchors.centerIn: parent; name: card.icon; size: 20; color: Theme.accent }
    }
    Label { x: 68; y: 13; width: parent.width - 84; font.pixelSize: Theme.px(15); font.weight: Font.Bold; text: card.title; elide: Text.ElideRight }
    Label { x: 68; y: 36; width: parent.width - 84; font.pixelSize: Theme.px(13); text: card.note; color: Theme.dim; elide: Text.ElideRight; maximumLineCount: 1 }
}
