import QtQuick

Column {
    id: root
    width: 368
    spacing: 12

    readonly property real coldest: Math.min(...Weather.days.map(d => d.low))
    readonly property real span: Math.max(1, Math.max(...Weather.days.map(d => d.high)) - coldest)

    TownPick { width: parent.width }
    Item {
        width: parent.width
        height: 52
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: Weather.icon
            size: 38
        }
        Label {
            x: 50
            mono: true
            font.pixelSize: Theme.px(26)
            font.weight: Font.DemiBold
            text: Weather.temperature
        }
        Label {
            x: 50
            y: 32
            text: Weather.sky + (Weather.feels !== "" ? ", feels like " + Weather.feels : "")
            color: Theme.dim
        }
        Label {
            visible: Weather.ready
            anchors.right: parent.right
            horizontalAlignment: Text.AlignRight
            font.pixelSize: Theme.px(13)
            lineHeight: 1.4
            text: "Rain " + Weather.rain + "%\nWind " + Weather.wind + " km/h"
            color: Theme.dim
        }
    }
    Rectangle {
        visible: Weather.hours.length > 0
        width: parent.width
        height: 82
        radius: 12
        color: Theme.deep
        Row {
            anchors.fill: parent
            anchors.margins: 6
            Repeater {
                model: Weather.hours
                Item {
                    id: hour
                    required property var modelData
                    width: (root.width - 12) / Math.max(1, Weather.hours.length)
                    height: 70
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4
                        mono: true
                        font.pixelSize: Theme.px(12)
                        text: hour.modelData.label
                        color: Theme.dim
                    }
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 25
                        name: hour.modelData.icon
                        size: 20
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 49
                        mono: true
                        font.pixelSize: Theme.px(13)
                        text: hour.modelData.value
                    }
                }
            }
        }
    }
    Column {
        Repeater {
            model: Weather.days
            Item {
                id: day
                required property var modelData
                width: root.width
                height: 32
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: day.modelData.label
                }
                Icon {
                    x: 96
                    anchors.verticalCenter: parent.verticalCenter
                    name: day.modelData.icon
                }
                Rectangle {
                    x: 126
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.width - 126 - 96
                    height: 6
                    radius: 3
                    color: Theme.deep
                    Rectangle {
                        x: parent.width * (day.modelData.low - root.coldest) / root.span
                        width: Math.max(6, parent.width * (day.modelData.high - day.modelData.low) / root.span)
                        height: 6
                        radius: 3
                        color: Theme.accent
                    }
                }
                Label {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    mono: true
                    font.pixelSize: Theme.px(13)
                    text: Math.round(day.modelData.low) + "° / " + Math.round(day.modelData.high) + "°"
                }
            }
        }
    }
}
