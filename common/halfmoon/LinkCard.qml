import QtQuick

// One network device: its state and its addresses. Click a line to copy it.
Rectangle {
    id: root
    required property var link
    readonly property bool up: link.state === 100
    readonly property var facts: [
        { name: "Address", value: link.address ?? "" },
        { name: "Router", value: link.gateway ?? "" },
        { name: "DNS", value: link.dns.join(", ") },
        { name: "Device", value: link.mac ?? "" },
        { name: "Speed", value: up ? (link.speed ?? "").replace(/^unknown$/, "") : "" }
    ].filter(f => f.value !== "")

    height: 74 + lines.implicitHeight + (facts.length > 0 ? 8 : 0)
    radius: 14
    color: Theme.deep

    Icon {
        x: 20
        y: 26
        name: root.link.type === "wifi" ? "wifi" : "wired"
        size: 22
        color: root.up ? Theme.accent : Theme.dim
    }
    Label {
        x: 58
        y: 16
        width: action.x - x - 10
        text: root.link.connection ?? (root.link.type === "wifi" ? "Wi-Fi" : "Wired")
        font.weight: Font.Bold
        elide: Text.ElideRight
    }
    Label {
        x: 58
        y: 37
        font.pixelSize: Theme.px(13)
        text: (root.up ? "Connected" : root.link.state === 20 ? "Unplugged" : root.link.state > 30 && root.link.state < 100 ? "Connecting" : "Not connected") + ", " + root.link.device
        color: Theme.dim
    }
    TextButton {
        id: action
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 19
        visible: root.link.state >= 30
        text: root.up ? "Disconnect" : "Connect"
        onClicked: Net.setLink(root.link)
    }
    Column {
        id: lines
        x: 10
        y: 70
        width: parent.width - 20
        Repeater {
            model: root.facts
            Press {
                id: fact
                required property var modelData
                width: lines.width
                height: 32
                onClicked: Tools.copy(modelData.value)
                Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: fact.modelData.name; color: Theme.dim }
                Label {
                    x: 100
                    width: parent.width - x - 10
                    anchors.verticalCenter: parent.verticalCenter
                    mono: true
                    font.pixelSize: Theme.px(13)
                    text: fact.modelData.value
                    elide: Text.ElideRight
                }
            }
        }
    }
}
