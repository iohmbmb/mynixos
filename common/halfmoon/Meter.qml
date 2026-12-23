import QtQuick
import Quickshell.Services.Pipewire

// A thin live level. It only listens while it is on screen.
Rectangle {
    id: root
    property var node: null
    property bool on: true
    implicitHeight: 4
    radius: 2
    color: Theme.raised
    PwNodePeakMonitor {
        id: monitor
        node: root.node
        enabled: root.on && root.node !== null
    }
    Rectangle {
        width: root.on ? root.width * Math.max(0, Math.min(1, monitor.peak)) : 0
        height: parent.height
        radius: 2
        color: Theme.second
        Behavior on width { NumberAnimation { duration: 80 } }
    }
}
