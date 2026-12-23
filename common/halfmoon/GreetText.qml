import QtQuick

// The shell's own lettering, with a small shadow so it reads over any picture.
Text {
    id: root
    property color shade: "transparent"
    property real drop: Math.max(1, Math.round(font.pixelSize / 45))

    font.family: Config.font
    font.pixelSize: 16
    font.weight: Font.DemiBold
    textFormat: Text.PlainText

    Text {
        z: -1
        x: root.drop
        y: root.drop
        width: root.width
        text: root.text
        color: root.shade
        font: root.font
        textFormat: Text.PlainText
        horizontalAlignment: root.horizontalAlignment
    }
}
