import QtQuick

Item {
    id: root
    property string icon: ""
    property string text: ""
    property bool active: false
    signal clicked()

    implicitWidth: row.implicitWidth + 32
    implicitHeight: 44

    PixelBox {
        anchors.fill: parent
        color: root.active ? Theme.warn : Theme.accent
        opacity: hover.hovered || root.active ? 1 : 0.82
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10
        PixelIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            name: root.icon
        }
        GreetText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            color: Theme.ink
        }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: root.clicked()
    }
}
