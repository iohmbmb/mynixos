import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Draws the wallpaper. A new one opens in a growing circle from the bottom.
PanelWindow {
    id: win

    required property var modelData
    property string shown: ""
    property string next: ""

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.deep
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "halfmoon-wallpaper"

    function change() {
        const path = Wallpapers.current;
        if (path === "" || path === next || (next === "" && path === shown))
            return;
        if (next !== "")
            settle();
        next = path;
    }
    function settle() {
        grow.stop();
        hold.stop();
        shown = next;
        next = "";
        circle.reach = 0;
    }
    Connections {
        target: Wallpapers
        function onCurrentChanged() { win.change(); }
    }
    Component.onCompleted: change()

    Picture { width: win.width; height: win.height; ratio: win.devicePixelRatio; source: win.shown !== "" ? "file://" + win.shown : "" }

    ClippingRectangle {
        id: circle
        property real reach: 0
        width: reach * 2
        height: reach * 2
        radius: reach
        x: win.width / 2 - reach
        y: win.height - reach
        color: "transparent"
        visible: reach > 0

        Picture {
            width: win.width
            height: win.height
            ratio: win.devicePixelRatio
            x: -circle.x
            y: -circle.y
            source: win.next !== "" ? "file://" + win.next : ""
            onStatusChanged: {
                if (status === Image.Ready)
                    grow.restart();
                else if (status === Image.Error)
                    win.next = "";
            }
        }
    }
    NumberAnimation {
        id: grow
        target: circle
        property: "reach"
        from: 1
        to: Math.sqrt(win.width * win.width / 4 + win.height * win.height)
        duration: 700
        easing.type: Easing.OutCubic
        onFinished: hold.restart()
    }
    // Lets the lower picture load before the circle goes away.
    Timer {
        id: hold
        interval: 400
        onTriggered: win.settle()
    }
}
