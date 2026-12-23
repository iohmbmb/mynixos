import QtQuick
import Quickshell

// The big time and date on the lock screen.
Column {
    id: root
    SystemClock { id: clock; precision: SystemClock.Minutes }

    spacing: 4
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Label {
            id: hours
            font.pixelSize: 92
            font.weight: Font.DemiBold
            font.letterSpacing: -2
            lineHeight: 0.9
            text: Config.clock24 ? Qt.formatDateTime(clock.date, "HH:mm") : Qt.formatDateTime(clock.date, "h:mm AP").replace(/ .*/, "")
        }
        Label {
            visible: !Config.clock24
            anchors.baseline: hours.baseline
            font.pixelSize: Theme.px(22)
            font.weight: Font.DemiBold
            text: Qt.formatDateTime(clock.date, "AP")
            color: Theme.dim
        }
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        font.pixelSize: Theme.px(17)
        text: clock.date.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")
        color: Theme.dim
    }
}
