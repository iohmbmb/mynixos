import QtQuick

Text {
    property bool mono: false

    color: Theme.text
    font.family: mono ? Config.mono : Config.font
    font.pixelSize: Theme.px(14)
    font.weight: Font.Medium
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
