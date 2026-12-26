import QtQuick
import Quickshell

// Your connections, the Wi-Fi around you and what is saved.
FloatingWindow {
    id: win
    title: "Halfmoon Network"
    implicitWidth: Math.max(AppSize.width, minimumSize.width)
    implicitHeight: Math.max(AppSize.height, minimumSize.height)
    minimumSize: Qt.size(700, 360)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.networkWindow = false
    onClosed: Ui.networkWindow = false
    Component.onCompleted: Net.refresh()
    Component.onDestruction: Net.asking = ""

    property string forgetting: ""
    Timer {
        running: win.forgetting !== ""
        interval: 4000
        onTriggered: win.forgetting = ""
    }

    Heading { x: 24; y: 12; height: 34; text: "Network" }
    Label {
        x: 130
        y: 12
        width: parent.width - 330
        height: 34
        text: Net.working ? "Working..." : Net.asking === "" ? Net.problem : ""
        color: Net.working ? Theme.dim : Theme.warn
        elide: Text.ElideRight
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 12
        spacing: 6
        TextButton {
            height: 34
            size: 13
            text: "Advanced"
            onClicked: Quickshell.execDetached([Config.terminal, "-e", "nmtui"])
        }
        IconButton { icon: "x"; iconSize: 15; onClicked: Ui.networkWindow = false }
    }

    Row {
        id: sides
        x: 22
        y: 56
        width: parent.width - 44
        height: parent.height - y
        spacing: 16

        Flickable {
            width: (sides.width - 16) / 2
            height: parent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: here.implicitHeight + 22
            Column {
                id: here
                width: parent.width
                spacing: 10

                Heading { text: "This computer" }
                Repeater {
                    model: Net.links
                    LinkCard {
                        required property var modelData
                        width: here.width
                        link: modelData
                    }
                }
                Label {
                    visible: Net.links.length === 0
                    text: "No network device found. Is NetworkManager running?"
                    color: Theme.dim
                }
                Rectangle {
                    width: parent.width
                    height: 130
                    radius: 14
                    clip: true
                    color: Theme.deep
                    Label { x: 16; y: 12; text: "Down" }
                    Label { x: 66; y: 12; mono: true; text: Stats.down.toFixed(1) + " MB/s" }
                    Label { x: 190; y: 12; text: "Up"; color: Theme.dim }
                    Label { x: 220; y: 12; mono: true; text: Stats.up.toFixed(1) + " MB/s"; color: Theme.dim }
                    Graph {
                        y: 44
                        width: parent.width
                        height: 86
                        values: Stats.history.down
                        peak: Math.max(1, ...Stats.history.down)
                        color: Theme.accent
                    }
                }
            }
        }

        Flickable {
            width: (sides.width - 16) / 2
            height: parent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: around.implicitHeight + 22
            Column {
                id: around
                width: parent.width
                spacing: 6

                ToggleRow {
                    visible: Net.hasWifi
                    width: parent.width
                    text: "Wi-Fi"
                    on: Net.wifiOn
                    onFlipped: Net.setWifi(!Net.wifiOn)
                }
                Repeater {
                    model: Net.hasWifi && Net.wifiOn ? Net.networks : []
                    Column {
                        id: spot
                        required property var modelData
                        width: around.width
                        spacing: 6
                        ListRow {
                            width: parent.width
                            icon: spot.modelData.secure ? "lock" : "wifi"
                            text: spot.modelData.name
                            note: (spot.modelData.active ? "Connected, " : spot.modelData.known ? "Saved, " : "") + spot.modelData.signal + "%"
                            chosen: spot.modelData.active
                            onClicked: Net.asking === spot.modelData.name ? Net.asking = "" : Net.join(spot.modelData)
                        }
                        // The password box opens under the network it is for.
                        Rectangle {
                            visible: Net.asking === spot.modelData.name
                            width: parent.width
                            height: 84
                            radius: 12
                            color: Theme.deep
                            onVisibleChanged: if (visible) key.forceActiveFocus()
                            Component.onCompleted: if (visible) key.forceActiveFocus()
                            Field {
                                id: key
                                x: 16
                                width: parent.width - 130
                                height: 48
                                hint: "Password for " + spot.modelData.name
                                echoMode: TextInput.Password
                                onAccepted: Net.joinWith(spot.modelData.name, text)
                                Keys.onEscapePressed: Net.asking = ""
                            }
                            TextButton {
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                y: 8
                                active: key.text !== ""
                                text: "Connect"
                                onClicked: Net.joinWith(spot.modelData.name, key.text)
                            }
                            Label {
                                x: 16
                                y: 52
                                width: parent.width - 32
                                font.pixelSize: Theme.px(13)
                                text: Net.working ? "Connecting..." : Net.problem !== "" ? Net.problem : "Saved for next time"
                                color: !Net.working && Net.problem !== "" ? Theme.warn : Theme.dim
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
                TextButton {
                    visible: Net.hasWifi && Net.wifiOn
                    height: 32
                    size: 13
                    text: "Look again"
                    onClicked: Net.rescan()
                }

                Item { width: 1; height: 6 }
                Heading { text: "Saved connections" }
                Repeater {
                    model: Net.saved
                    Rectangle {
                        id: kept
                        required property var modelData
                        readonly property bool vpn: modelData.type === "vpn" || modelData.type === "wireguard"
                        width: around.width
                        height: 58
                        radius: 12
                        color: Theme.deep
                        Icon {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            name: kept.vpn ? "key" : kept.modelData.type === "802-11-wireless" ? "wifi" : "wired"
                            color: kept.modelData.active ? Theme.accent : Theme.text
                        }
                        Label {
                            x: 46
                            y: 9
                            width: tools.x - x - 8
                            text: kept.modelData.name
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Label {
                            x: 46
                            y: 30
                            font.pixelSize: Theme.px(13)
                            text: kept.modelData.active ? "Connected" : kept.vpn ? "VPN" : "Not connected"
                            color: Theme.dim
                        }
                        Row {
                            id: tools
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            TextButton {
                                visible: kept.vpn
                                height: 32
                                size: 13
                                active: kept.modelData.active
                                text: kept.modelData.active ? "On" : "Off"
                                onClicked: Net.setVpn(kept.modelData)
                            }
                            TextButton {
                                height: 32
                                size: 13
                                idle: kept.modelData.auto ? Theme.raised : "transparent"
                                text: kept.modelData.auto ? "Automatic" : "Manual"
                                onClicked: Net.setAuto(kept.modelData)
                            }
                            TextButton {
                                height: 32
                                size: 13
                                idle: "transparent"
                                active: win.forgetting === kept.modelData.id
                                text: active ? "Sure?" : "Forget"
                                onClicked: {
                                    if (active)
                                        Net.forget(kept.modelData);
                                    win.forgetting = active ? "" : kept.modelData.id;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
