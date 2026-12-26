import QtQuick

// Every installed font, written in itself.
Rectangle {
    id: root
    property string title: ""
    property string key: "font"        // font, or mono for the one with even widths
    property bool open: false
    readonly property string now: Config[key]
    readonly property var found: (key === "mono" ? Fonts.mono : Fonts.all).filter(f => f.toLowerCase().includes(search.text.trim().toLowerCase()))

    implicitHeight: 52 + (open ? 364 : 0)
    radius: 14
    color: Theme.deep
    clip: true
    onOpenChanged: {
        if (!open)
            return;
        search.text = "";
        Fonts.look();
        search.forceActiveFocus();
        list.positionViewAtIndex(Math.max(0, found.indexOf(now)), ListView.Center);
    }
    Press {
        width: parent.width
        height: 52
        radius: 14
        onClicked: root.open = !root.open
        Label { x: 16; height: parent.height; font.weight: Font.DemiBold; text: root.title }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 42
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            font.family: root.now
            font.pixelSize: Theme.px(17)
            color: Theme.text
            text: root.now
        }
        Icon { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; name: "down"; size: 14 }
    }
    Rectangle {
        visible: root.open
        x: 14
        y: 54
        width: parent.width - 28
        height: 42
        radius: 12
        color: Theme.raised
        Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
        Field { id: search; x: 40; width: parent.width - 54; height: parent.height; hint: root.key === "mono" ? "Search fonts with even widths" : "Search your fonts"; Keys.onEscapePressed: root.open = false }
    }
    ListView {
        id: list
        visible: root.open
        x: 14
        y: 104
        width: parent.width - 28
        height: 300
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.open ? root.found : []
        delegate: Press {
            id: one
            required property string modelData
            width: ListView.view.width
            height: 40
            active: root.now === modelData
            onClicked: Config.change(root.key, modelData)
            Text { x: 12; width: parent.width * 0.55; height: parent.height; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; textFormat: Text.PlainText; font.family: one.modelData; font.pixelSize: Theme.px(17); color: one.ink; text: one.modelData }
            Text { anchors.right: parent.right; anchors.rightMargin: 12; height: parent.height; verticalAlignment: Text.AlignVCenter; textFormat: Text.PlainText; font.family: one.modelData; font.pixelSize: Theme.px(14); color: one.active ? Theme.ink : Theme.dim; text: root.key === "mono" ? "20:14  42%" : "The moon is up" }
        }
    }
    Label { visible: root.open && root.found.length === 0; x: 26; y: 112; color: Theme.dim; text: "No font by that name." }
}
