import QtQuick

// A field: icon on the left, content in the middle.
Item {
    id: slot
    property string icon: ""
    property real k: 1
    property bool alarm: false
    default property alias content: middle.data
    width: Math.round(400 * k)
    height: Math.round(60 * k)
    PixelBox {
        anchors.fill: parent
        unit: Math.max(3, Math.round(4 * slot.k))
        color: slot.alarm ? Theme.warn : Theme.accent
        opacity: 0.9
    }
    PixelIcon {
        x: Math.round(20 * slot.k)
        anchors.verticalCenter: parent.verticalCenter
        name: slot.icon
        unit: Math.max(2, Math.round(2 * slot.k))
    }
    Item {
        id: middle
        x: Math.round(56 * slot.k)
        width: parent.width - 2 * x
        height: parent.height
    }
}
