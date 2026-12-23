import QtQuick

Column {
    id: root
    width: 348
    spacing: 4

    Component.onCompleted: Net.refresh()

    Item {
        width: parent.width
        height: 40
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: Net.kind
            size: 22
        }
        Label {
            x: 34
            y: 1
            width: 190
            font.pixelSize: Theme.px(15)
            font.weight: Font.Bold
            text: Net.kind === "offline" ? "Not connected" : Net.kind === "wired" ? "Wired connection" : Net.name
            elide: Text.ElideRight
        }
        Label {
            x: 34
            y: 21
            mono: true
            font.pixelSize: Theme.px(13)
            text: Stats.address
            color: Theme.dim
        }
        Label {
            anchors.right: parent.right
            y: 2
            mono: true
            font.pixelSize: Theme.px(13)
            text: "↓ " + Stats.down.toFixed(1) + " MB/s"
        }
        Label {
            anchors.right: parent.right
            y: 21
            mono: true
            font.pixelSize: Theme.px(13)
            text: "↑ " + Stats.up.toFixed(1) + " MB/s"
            color: Theme.dim
        }
    }
    Graph {
        width: parent.width
        height: 56
        values: Stats.history.down
        peak: Math.max(1, ...Stats.history.down)
        color: Theme.accent
    }
    Item { width: 1; height: 4 }

    ToggleRow {
        visible: Net.hasWifi
        width: parent.width
        text: "Wi-Fi"
        on: Net.wifiOn
        onFlipped: Net.setWifi(!Net.wifiOn)
    }
    Repeater {
        model: Net.hasWifi && Net.wifiOn ? Net.nearby : []
        ListRow {
            required property var modelData
            width: root.width
            icon: "wifi"
            text: modelData.name
            note: modelData.active ? "Connected" : modelData.known ? "Saved" : modelData.signal >= 60 ? "Strong" : modelData.signal >= 35 ? "Fair" : "Weak"
            chosen: modelData.active
            onClicked: Net.join(modelData)
        }
    }
    Repeater {
        model: Net.vpns
        ToggleRow {
            required property var modelData
            width: root.width
            height: 38
            text: modelData.name
            on: modelData.active
            onFlipped: Net.setVpn(modelData)
        }
    }
    Item { width: 1; height: 4 }
    TextButton {
        width: parent.width
        text: "Open Network"
        onClicked: {
            Ui.close();
            Ui.networkWindow = true;
        }
    }
}
