import QtQuick

TextInput {
    id: field
    property string hint: ""

    color: Theme.text
    font.family: Config.font
    font.pixelSize: Theme.px(15)
    font.weight: Font.Medium
    selectionColor: Theme.accent
    selectedTextColor: Theme.ink
    selectByMouse: true
    clip: true
    verticalAlignment: TextInput.AlignVCenter

    Label {
        anchors.fill: parent
        visible: field.text === ""
        text: field.hint
        font.pixelSize: field.font.pixelSize
        color: Theme.dim
        elide: Text.ElideRight
    }
}
