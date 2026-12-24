import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Widgets

Row {
    id: root
    property string screenName: ""
    property string panel: ""
    property bool main: true
    property real room: 1920
    // On narrow screens the numbers step aside, so nothing meets the half moon.
    readonly property bool tight: room < 1400 * Config.textScale
    readonly property bool tighter: room < 1200 * Config.textScale

    spacing: 10

    function percent(v) { return Math.round(v * 100) + "%"; }

    Pill {
        visible: root.main && Focus.on
        BarButton {
            icon: Focus.paused ? "pause" : Focus.resting ? "cup" : "focus"
            text: root.tighter ? "" : Focus.brief
            onClicked: Ui.focusWindow = !Ui.focusWindow
        }
    }
    Pill {
        visible: root.main
        BarButton {
            icon: "chip"
            text: root.tighter ? "" : root.percent(Stats.hasGpu ? Stats.vramUsed / Stats.vramTotal : Stats.cpu)
            active: root.panel === "system"
            onClicked: Ui.toggle("system", root.screenName)
        }
    }
    Pill {
        visible: root.main
        BarButton {
            icon: Audio.soundMuted ? "soundOff" : Audio.headphones ? "head" : "sound"
            text: root.tighter ? "" : Audio.soundMuted ? "Off" : root.percent(Audio.sound)
            active: root.panel === "sound"
            onClicked: Ui.toggle("sound", root.screenName)
            wheel: true
            onScrolled: direction => { Audio.setSound(Audio.sound + direction * 0.05); Ui.flash("sound"); }
        }
        BarButton {
            icon: Audio.micMuted ? "micOff" : "mic"
            text: root.tight ? "" : Audio.micMuted ? "Off" : root.percent(Audio.mic)
            onClicked: Ui.toggle("sound", root.screenName)
            wheel: true
            onScrolled: direction => { Audio.setMic(Audio.mic + direction * 0.05); Ui.flash("mic"); }
        }
        BarButton {
            visible: Brightness.available
            icon: "light"
            text: root.tight ? "" : root.percent(Brightness.level)
            active: root.panel === "light"
            onClicked: Ui.toggle("light", root.screenName)
            wheel: true
            onScrolled: direction => { Brightness.set(0, Brightness.level + direction * 0.05); Ui.flash("light"); }
        }
        BarButton {
            visible: Bluetooth.defaultAdapter !== null
            icon: "bt"
            opacity: Bluetooth.defaultAdapter?.enabled ? 1 : 0.45
            active: root.panel === "bluetooth"
            onClicked: Ui.toggle("bluetooth", root.screenName)
        }
        BarButton {
            icon: Net.kind
            active: root.panel === "network"
            onClicked: Ui.toggle("network", root.screenName)
        }
        BarButton {
            visible: UPower.displayDevice?.isLaptopBattery ?? false
            icon: UPower.onBattery ? "bat" : "plug"
            text: root.percent(UPower.displayDevice?.percentage ?? 0)
            active: root.panel === "battery"
            onClicked: Ui.toggle("battery", root.screenName)
        }
    }
    Pill {
        Repeater {
            model: root.main ? SystemTray.items : null
            Press {
                id: entry
                required property var modelData
                y: 4
                width: 30
                height: 27
                radius: 8
                onClicked: {
                    if (modelData.onlyMenu)
                        menu.open();
                    else
                        modelData.activate();
                }
                wheel: true
                onScrolled: direction => modelData.scroll(direction * 120, false)
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 17
                    source: entry.modelData.icon
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: if (entry.modelData.hasMenu) menu.open()
                }
                TapHandler {
                    acceptedButtons: Qt.MiddleButton
                    onTapped: entry.modelData.secondaryActivate()
                }
                QsMenuAnchor {
                    id: menu
                    menu: entry.modelData.menu
                    anchor.item: entry
                    anchor.edges: Edges.Bottom | Edges.Right
                    anchor.gravity: Edges.Bottom | Edges.Left
                }
            }
        }
        BarButton {
            icon: Settings.silent ? "mute" : "bell"
            active: root.panel === "center"
            onClicked: Ui.toggle("center", root.screenName)
            Rectangle {
                x: parent.width - 11
                y: 4
                width: 8
                height: 8
                radius: 4
                visible: Notifs.list.length > 0
                color: Theme.warn
            }
        }
    }
}
