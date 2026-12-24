import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Pair your phone, see its battery, send it files.
FloatingWindow {
    id: win
    title: "Halfmoon Phone"
    implicitWidth: 600
    implicitHeight: 640
    minimumSize: Qt.size(500, 400)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.phoneWindow = false
    onClosed: Ui.phoneWindow = false
    Component.onCompleted: { Phone.watchers++; Phone.act("refresh"); }
    Component.onDestruction: Phone.watchers--

    property string leaving: ""

    Heading { x: 24; y: 14; height: 40; text: "Phone" }
    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.phoneWindow = false }

    Flickable {
        x: 22
        y: 62
        width: parent.width - 44
        height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 24
        Column {
            id: page
            width: parent.width
            spacing: 10

            Label {
                width: parent.width
                visible: text !== ""
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                color: Theme.dim
                text: !Phone.known ? "Looking for your phone..."
                    : !Phone.installed ? "Add this line to your configuration and rebuild:\n\nhalfmoon.phone = true;\n\nIt installs KDE Connect and opens its ports, 1714 to 1764. Then install KDE Connect on your phone, and it appears here."
                    : !Phone.on ? "KDE Connect is starting..."
                    : Phone.list.length === 0 ? "No phone found yet. Open KDE Connect on it, on the same Wi-Fi as this computer." : ""
            }
            Repeater {
                model: Phone.list.slice().sort((a, b) => (b.paired - a.paired) || (b.near - a.near)).filter(p => p.paired || p.near)
                Rectangle {
                    id: one
                    required property var modelData
                    readonly property bool ready: modelData.paired && modelData.near
                    width: page.width
                    height: inside.implicitHeight + 32
                    radius: 16
                    color: drop.containsDrag ? Theme.raised : Theme.deep
                    border.width: drop.containsDrag ? 2 : 0
                    border.color: Theme.accent
                    Column {
                        id: inside
                        x: 16
                        y: 16
                        width: parent.width - 32
                        spacing: 12
                        Item {
                            width: parent.width
                            height: 42
                            Icon { y: 9; name: "phone"; size: 24; color: one.ready ? Theme.accent : Theme.dim }
                            Label { x: 40; width: parent.width - 130; text: one.modelData.name; font.pixelSize: Theme.px(16); font.weight: Font.Bold; elide: Text.ElideRight }
                            Label { x: 40; y: 22; width: parent.width - 130; font.pixelSize: Theme.px(13); color: Theme.dim; elide: Text.ElideRight
                                text: one.modelData.asks ? "Wants to pair with this computer" : one.modelData.asked ? "Accept it on the phone" : !one.modelData.paired ? "Not paired" : one.modelData.near ? "Connected" : "Paired, not here right now" }
                            Label { anchors.right: parent.right; height: parent.height; visible: one.ready && one.modelData.charge >= 0; mono: true; color: one.modelData.charge <= 15 && !one.modelData.charging ? Theme.warn : Theme.text
                                text: one.modelData.charge + "%" + (one.modelData.charging ? ", charging" : "") }
                        }
                        Label {
                            visible: (one.modelData.asks || one.modelData.asked) && one.modelData.code !== ""
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: "Both screens must show this code: " + one.modelData.code
                            font.weight: Font.DemiBold
                        }
                        Flow {
                            width: parent.width
                            spacing: 8
                            TextButton { height: 40; visible: !one.modelData.paired && !one.modelData.asks && !one.modelData.asked; active: true; text: "Pair"; onClicked: Phone.act("pair", one.modelData.id) }
                            TextButton { height: 40; visible: one.modelData.asks; active: true; text: "Accept"; onClicked: Phone.act("accept", one.modelData.id) }
                            TextButton { height: 40; visible: one.modelData.asks || one.modelData.asked; text: one.modelData.asks ? "Refuse" : "Cancel"; onClicked: Phone.act("refuse", one.modelData.id) }
                            TextButton { height: 40; visible: one.ready; text: "Make it ring"; onClicked: Phone.act("ring", one.modelData.id) }
                            TextButton { height: 40; visible: one.ready; text: "Send what I copied"; onClicked: Phone.act("clipboard", one.modelData.id) }
                            TextButton { height: 40; visible: one.modelData.paired; text: win.leaving === one.modelData.id ? "Sure?" : "Unpair"
                                onClicked: {
                                    if (win.leaving === one.modelData.id)
                                        Phone.act("unpair", one.modelData.id);
                                    win.leaving = win.leaving === one.modelData.id ? "" : one.modelData.id;
                                } }
                        }
                        Label {
                            width: parent.width
                            visible: one.ready
                            wrapMode: Text.WordWrap
                            font.pixelSize: Theme.px(13)
                            color: Theme.dim
                            text: Phone.sending ? "Sending..." : "Drop files here to send them, or right-click them in Files."
                        }
                    }
                    DropArea {
                        id: drop
                        anchors.fill: parent
                        enabled: one.ready
                        onEntered: drag => { if (!drag.hasUrls) drag.accepted = false; }
                        onDropped: d => {
                            Phone.send(Logic.paths(d.urls), one.modelData.id);
                            d.accept(Qt.CopyAction);
                        }
                    }
                }
            }
            Label {
                width: parent.width
                visible: Phone.installed
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.px(13)
                color: Theme.dim
                text: "What the phone may do, such as sending its notifications, is chosen in the KDE Connect app on the phone. Files it sends arrive in Downloads."
            }
        }
    }
}
