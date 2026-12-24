import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Arrange your screens by dragging them, and choose how each one looks.
FloatingWindow {
    id: win
    title: "Halfmoon Screens"
    implicitWidth: 760
    implicitHeight: 780
    minimumSize: Qt.size(600, 460)
    color: Theme.panel
    onVisibleChanged: if (!visible) Ui.screensWindow = false
    onClosed: Ui.screensWindow = false
    Component.onCompleted: Screens.look()

    property string picked: ""
    readonly property var one: Screens.draft.find(s => s.name === picked) ?? Screens.draft.find(s => s.name === Ui.mainScreen) ?? Screens.draft[0] ?? null
    readonly property var on: Screens.draft.filter(s => !s.off)
    readonly property var mode: one?.modes.find(m => m.w === one.pw && m.h === one.ph) ?? null
    function set(what) { Screens.change(one.name, what); }
    // Keeps the size of things when the resolution changes.
    function resolution(m) {
        const fits = Logic.scales(m.w, m.h);
        const near = fits.reduce((a, b) => Math.abs(b - one.scale) < Math.abs(a - one.scale) ? b : a, fits[0] ?? 1);
        set({ pw: m.w, ph: m.h, rate: m.rates[0], scale: near });
    }

    Heading { x: 24; y: 14; height: 40; text: "Screens" }
    IconButton { anchors.right: parent.right; anchors.rightMargin: 22; y: 14; width: 40; height: 40; icon: "x"; iconSize: 15; onClicked: Ui.screensWindow = false }

    // The arrangement
    Rectangle {
        id: table
        x: 22
        y: 62
        width: parent.width - 44
        height: Math.min(260, parent.height * 0.36)
        radius: 16
        color: Theme.deep
        readonly property real wide: Math.max(1, ...win.on.map(s => s.x + s.w))
        readonly property real tall: Math.max(1, ...win.on.map(s => s.y + s.h))
        readonly property real k: Math.min((width - 60) / wide, (height - 50) / tall)
        readonly property real startX: (width - wide * k) / 2
        readonly property real startY: (height - tall * k) / 2
        Repeater {
            model: win.on
            Rectangle {
                id: sheet
                required property var modelData
                readonly property bool chosen: win.one?.name === modelData.name
                readonly property real homeX: table.startX + modelData.x * table.k
                readonly property real homeY: table.startY + modelData.y * table.k
                x: homeX
                y: homeY
                z: carry.active ? 2 : 1
                width: modelData.w * table.k - 4
                height: modelData.h * table.k - 4
                radius: 10
                color: Theme.raised
                opacity: carry.active ? 0.85 : 1
                border.width: chosen ? 2 : 1
                border.color: chosen ? Theme.accent : Theme.off
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 12
                    Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: sheet.modelData.about; font.weight: Font.Bold; elide: Text.ElideRight }
                    Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: sheet.modelData.name + (Screens.main === sheet.modelData.name ? ", main" : ""); font.pixelSize: Theme.px(12); color: Theme.dim; elide: Text.ElideRight }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: win.picked = sheet.modelData.name }
                DragHandler {
                    id: carry
                    enabled: win.on.length > 1 && Screens.trial === 0
                    onActiveChanged: {
                        const name = sheet.modelData.name;
                        if (active) {
                            win.picked = name;
                            return;
                        }
                        const to = { x: Math.round((sheet.x - table.startX) / table.k), y: Math.round((sheet.y - table.startY) / table.k) };
                        sheet.x = Qt.binding(() => sheet.homeX);
                        sheet.y = Qt.binding(() => sheet.homeY);
                        Qt.callLater(() => Screens.change(name, to));
                    }
                }
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 24
            visible: win.on.length > 1
            text: "Drag a screen to where it stands on your desk"
            font.pixelSize: Theme.px(12)
            color: Theme.dim
        }
    }

    Flickable {
        x: 22
        y: table.y + table.height + 10
        width: parent.width - 44
        height: parent.height - y - 78
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: page.implicitHeight + 16
        enabled: Screens.trial === 0
        opacity: enabled ? 1 : 0.4
        Column {
            id: page
            width: parent.width
            spacing: 8
            Label { visible: Screens.known && Screens.draft.length === 0; text: "Hyprland did not name any screen."; color: Theme.dim }

            Flow {
                width: parent.width
                spacing: 8
                visible: Screens.draft.length > 1
                Repeater {
                    model: Screens.draft
                    TextButton {
                        required property var modelData
                        height: 40
                        active: win.one?.name === modelData.name
                        text: modelData.about + (modelData.off ? ", off" : "")
                        onClicked: win.picked = modelData.name
                    }
                }
            }
            ToggleRow {
                width: parent.width
                height: 40
                visible: Screens.draft.length > 1
                text: "Use this screen"
                on: win.one !== null && !win.one.off
                onFlipped: win.set({ off: !win.one.off })
            }
            Column {
                width: parent.width
                spacing: 8
                visible: win.one !== null && !win.one.off

                Heading { height: 32; verticalAlignment: Text.AlignBottom; text: "Resolution" }
                Flow {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: (win.one?.modes ?? []).filter((m, i) => i < 10 || m === win.mode)
                        TextButton {
                            required property var modelData
                            height: 38
                            size: 13
                            active: win.mode === modelData
                            text: modelData.w + " x " + modelData.h
                            onClicked: win.resolution(modelData)
                        }
                    }
                }
                Heading { height: 32; verticalAlignment: Text.AlignBottom; visible: (win.mode?.rates.length ?? 0) > 1; text: "Images per second" }
                Flow {
                    width: parent.width
                    spacing: 8
                    visible: (win.mode?.rates.length ?? 0) > 1
                    Repeater {
                        model: win.mode?.rates ?? []
                        TextButton {
                            required property real modelData
                            height: 38
                            size: 13
                            active: Math.abs(win.one.rate - modelData) < 0.02
                            text: Number(modelData.toFixed(2)) + " Hz"
                            onClicked: win.set({ rate: modelData })
                        }
                    }
                }
                Heading { height: 32; verticalAlignment: Text.AlignBottom; text: "Size of everything" }
                Flow {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: win.one ? Logic.scales(win.one.pw, win.one.ph) : []
                        TextButton {
                            required property real modelData
                            height: 38
                            size: 13
                            active: Math.abs(win.one.scale - modelData) < 0.01
                            text: Math.round(modelData * 100) + "%"
                            onClicked: win.set({ scale: modelData })
                        }
                    }
                }
                Heading { height: 32; verticalAlignment: Text.AlignBottom; visible: !(win.one?.inside ?? true); text: "Turned" }
                Flow {
                    width: parent.width
                    spacing: 8
                    // The screen of a laptop turns with the laptop.
                    visible: !(win.one?.inside ?? true)
                    Repeater {
                        model: ["Upright", "A quarter", "Upside down", "Three quarters"]
                        TextButton {
                            required property string modelData
                            required property int index
                            height: 38
                            size: 13
                            active: win.one?.turn === index
                            text: modelData
                            onClicked: win.set({ turn: index })
                        }
                    }
                }
                ToggleRow {
                    width: parent.width
                    height: 44
                    visible: win.on.length > 1
                    text: "Main screen, with the clock's calendar and the system icons"
                    on: Screens.main === win.one?.name
                    onFlipped: if (!on) Screens.main = win.one.name
                }
            }
            Label {
                width: parent.width
                topPadding: 10
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.px(13)
                color: Theme.dim
                text: Screens.saved ? "This arrangement comes back whenever exactly these screens are connected. It wins over the monitor lines in your Hyprland settings."
                    : "What you keep is remembered for exactly these screens. Another set, such as the laptop alone, has its own arrangement."
            }
            TextButton { visible: Screens.saved !== null; height: 38; size: 13; text: "Forget it for these screens"; onClicked: Screens.forgetSaved() }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 70
        color: Screens.trial > 0 ? Theme.raised : Theme.panel
        Label {
            x: 24
            width: parent.width - buttons.width - 60
            height: parent.height
            wrapMode: Text.WordWrap
            text: Screens.trial > 0 ? "Does it look right? It goes back in " + Screens.trial + " s." : Screens.changed ? "You can try it first. Nothing is final yet." : ""
            font.weight: Screens.trial > 0 ? Font.Bold : Font.Medium
        }
        Row {
            id: buttons
            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            visible: Screens.trial > 0 || Screens.changed
            TextButton { height: 42; idle: Theme.deep; text: Screens.trial > 0 ? "Go back" : "Undo"; onClicked: Screens.trial > 0 ? Screens.goBack() : Screens.forget() }
            TextButton { height: 42; active: true; text: Screens.trial > 0 ? "Keep it" : "Try it"; onClicked: Screens.trial > 0 ? Screens.keep() : Screens.tryOut() }
        }
    }
}
