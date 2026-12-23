import QtQuick
import Quickshell.Widgets

FocusScope {
    id: root
    property bool open: false
    readonly property int count: Wallpapers.list.length
    readonly property int at: Math.max(0, Wallpapers.list.indexOf(Wallpapers.current))

    height: 322
    onOpenChanged: {
        if (open) {
            Wallpapers.refresh();
            forceActiveFocus();
        } else {
            // Closing any way but Done puts the old one back.
            Wallpapers.preview = "";
        }
    }
    function done() {
        Wallpapers.keep();
        Ui.close();
    }
    Keys.onLeftPressed: Wallpapers.step(-1)
    Keys.onRightPressed: Wallpapers.step(1)
    Keys.onReturnPressed: done()
    Keys.onEscapePressed: Ui.close()

    Item {
        y: 18
        width: parent.width
        height: 220
        clip: true
        Scroll { onStep: direction => Wallpapers.step(-direction) }

        Repeater {
            // Two on each side of the middle one.
            model: root.open || root.visible ? Wallpapers.list : []
            Item {
                id: card
                required property string modelData
                required property int index
                // The row loops: this is the shortest way round to the middle.
                readonly property int offset: {
                    let d = (index - root.at + root.count) % root.count;
                    return d > root.count / 2 ? d - root.count : d;
                }
                readonly property int far: Math.abs(offset)

                x: root.width / 2 - 170 + Math.sign(offset) * [0, 324, 588, 760][Math.min(3, far)]
                y: 14
                z: 10 - far
                width: 340
                height: 191
                scale: [1, 0.8, 0.64, 0.5][Math.min(3, far)]
                opacity: far > 2 ? 0 : 1
                visible: opacity > 0
                Behavior on x { Spring { duration: 360 } }
                Behavior on scale { Spring { duration: 360 } }
                Behavior on opacity { NumberAnimation { duration: 200 } }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: 18
                    color: Theme.deep
                    Image {
                        anchors.fill: parent
                        source: card.far <= 3 ? "file://" + card.modelData : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 680
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -3
                    radius: 21
                    color: "transparent"
                    border.width: 3
                    border.color: Theme.accent
                    visible: card.far === 0
                }
                TapHandler {
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: card.far === 0 ? root.done() : Wallpapers.preview = card.modelData
                }
            }
        }
        Label {
            anchors.centerIn: parent
            visible: root.count === 0
            horizontalAlignment: Text.AlignHCenter
            lineHeight: 1.4
            text: "No pictures found.\nPut some in " + Config.wallpapers
            color: Theme.dim
        }
    }

    Item {
        x: 24
        y: 248
        width: parent.width - 48
        height: 56
        Label {
            y: 4
            width: 300
            text: root.count > 0 ? Wallpapers.title(Wallpapers.current) : "Wallpaper"
            font.pixelSize: Theme.px(18)
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Label {
            y: 31
            font.pixelSize: Theme.px(13)
            text: Settings.match ? "Colours match this wallpaper" : Settings.palette + " colours"
            color: Theme.dim
        }
        Row {
            anchors.centerIn: parent
            spacing: 8
            IconButton { width: 44; height: 44; radius: 14; idle: Theme.raised; icon: "prev"; onClicked: Wallpapers.step(-1) }
            TextButton { width: 86; height: 44; radius: 14; active: true; text: "Done"; onClicked: root.done() }
            IconButton { width: 44; height: 44; radius: 14; idle: Theme.raised; icon: "next"; onClicked: Wallpapers.step(1) }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Repeater {
                model: Theme.names
                Item {
                    id: swatch
                    required property string modelData
                    readonly property bool on: !Settings.match && Settings.palette === modelData
                    width: 28
                    height: 36
                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 14
                        color: Theme.palettes[swatch.modelData].accent
                        border.width: 7
                        border.color: Theme.palettes[swatch.modelData].raised
                        scale: swatch.on ? 1.2 : hover.hovered ? 1.1 : 1
                        Behavior on scale { Spring { duration: 200 } }
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: {
                            Settings.palette = swatch.modelData;
                            Settings.match = false;
                        }
                    }
                }
            }
            TextButton {
                height: 36
                size: 13
                active: Settings.match
                text: "Match"
                onClicked: Settings.match = true
            }
        }
    }
}
