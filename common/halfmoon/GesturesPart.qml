import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// What each touch gesture does, on the Shortcuts page. Sized for fingers.
Item {
    id: win
    Component.onDestruction: Touch.practise = false

    property string changing: ""       // the gesture whose choices are open
    property bool apps: false          // choosing an app for it

    Flickable {
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 24
        Column {
            id: page
            width: parent.width
            spacing: 8

            Rectangle {
                width: parent.width
                height: status.implicitHeight + 28
                radius: 14
                color: Theme.deep
                Label {
                    id: status
                    x: 16
                    y: 14
                    width: parent.width - 32
                    wrapMode: Text.WordWrap
                    lineHeight: 1.15
                    readonly property bool trouble: !Touch.installed || !Touch.found || (!Touch.foldable && !Settings.touchAlways)
                    color: trouble ? Theme.warn : Theme.text
                    text: !Touch.installed ? "Touch is off on this computer. Set halfmoon.touch.enable = true; in its NixOS configuration."
                        : !Touch.found ? "No touchscreen found, or the shell may not read it yet. Restart the computer after the first rebuild."
                        : !Touch.foldable && !Settings.touchAlways ? "The switch that says when the laptop is folded was not found, so gestures stay off. Turn off \"Only in tablet mode\" to use them anyway."
                        : Touch.practise ? "Try your gestures: each one lights up below, and does nothing else."
                        : Touch.tablet ? "Tablet mode. Gestures are on." : Settings.touchAlways ? "Laptop mode. Gestures are on." : "Laptop mode. Gestures wait until you fold the screen back."
                }
            }
            TextButton {
                height: 44
                visible: Touch.installed
                text: Touch.practise ? "Stop practising" : "Practise"
                active: Touch.practise
                onClicked: Touch.practise = !Touch.practise
            }
            ToggleRow { width: parent.width; height: 40; text: "Only in tablet mode"; on: !Settings.touchAlways; onFlipped: Settings.touchAlways = !Settings.touchAlways }
            ToggleRow { width: parent.width; height: 40; text: "Turn the picture in tablet mode"; on: Settings.rotate; onFlipped: Settings.rotate = !Settings.rotate }
            LevelRow { width: parent.width; text: "Sensitivity"; value: Settings.touchSense; wheel: false; onMoved: v => Settings.touchSense = v }
            LevelRow { width: parent.width; text: "Keyboard"; value: (Settings.touchKeyboard - 200) / 300; wheel: false; onMoved: v => Settings.touchKeyboard = Math.round(200 + v * 300) }

            Repeater {
                model: Touch.gestures
                Column {
                    id: one
                    required property var modelData
                    required property int index
                    readonly property bool first: index === 0 || Touch.gestures[index - 1].group !== modelData.group
                    readonly property bool open: win.changing === modelData.id
                    readonly property string does: Touch.actionOf(modelData.id)
                    width: page.width
                    spacing: 8
                    Heading { visible: one.first; height: 38; verticalAlignment: Text.AlignBottom; text: one.modelData.group }
                    Press {
                        width: parent.width
                        height: 52
                        radius: 14
                        idle: one.open ? Theme.raised : Theme.deep
                        active: Touch.last === one.modelData.id
                        onClicked: {
                            win.apps = false;
                            win.changing = one.open ? "" : one.modelData.id;
                        }
                        Label { x: 16; height: parent.height; text: one.modelData.name; color: parent.parent.ink; font.pixelSize: Theme.px(15) }
                        Label {
                            anchors.right: parent.right
                            anchors.rightMargin: 16
                            width: parent.width - 220
                            height: parent.height
                            horizontalAlignment: Text.AlignRight
                            font.weight: Font.Bold
                            text: Touch.nameOf(one.does)
                            color: Touch.last === one.modelData.id ? Theme.ink : one.does === "" ? Theme.dim : Theme.accent
                            elide: Text.ElideRight
                        }
                    }
                    Flow {
                        visible: one.open && !win.apps
                        width: parent.width
                        spacing: 8
                        bottomPadding: 6
                        Repeater {
                            model: one.open ? Touch.actions : []
                            TextButton {
                                required property var modelData
                                height: 44
                                active: one.does === modelData.id
                                text: modelData.name
                                onClicked: {
                                    Touch.choose(one.modelData.id, modelData.id);
                                    win.changing = "";
                                }
                            }
                        }
                        TextButton { height: 44; active: one.does.startsWith("app:"); text: "Open an app"; onClicked: win.apps = true }
                    }
                    Column {
                        visible: one.open && win.apps
                        width: parent.width
                        spacing: 8
                        bottomPadding: 6
                        Rectangle {
                            width: parent.width
                            height: 46
                            radius: 12
                            color: Theme.deep
                            Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 16 }
                            Field { id: search; x: 42; width: parent.width - 56; height: parent.height; hint: "Which app?" }
                        }
                        Flow {
                            width: parent.width
                            spacing: 8
                            Repeater {
                                model: one.open && win.apps ? DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(search.text.toLowerCase()))
                                    .sort((a, b) => a.name.localeCompare(b.name)).slice(0, 24) : []
                                TextButton {
                                    required property var modelData
                                    height: 44
                                    active: one.does === "app:" + modelData.id
                                    text: modelData.name
                                    onClicked: {
                                        Touch.choose(one.modelData.id, "app:" + modelData.id);
                                        win.changing = "";
                                    }
                                }
                            }
                        }
                    }
                }
            }
            TextButton { height: 44; text: "Back to the usual ones"; onClicked: Settings.gestures = {} }
        }
    }
}
