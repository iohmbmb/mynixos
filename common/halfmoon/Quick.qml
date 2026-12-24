import QtQuick
import Quickshell
import Quickshell.Wayland
import "lib/logic.js" as Logic

// The quick question: a box in the middle of the screen. Ask, read, press Esc.
// The name of a routine starts it, without asking a model at all.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Ui.focusedScreen()) ?? Quickshell.screens[0]
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.alpha("#000000", 0.28)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "halfmoon-quick"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    property bool asked: false
    property int at: -1                // the routine picked with the arrow keys
    readonly property string typed: Logic.plainName(field.text)
    readonly property var routines: asked ? [] : field.text.trim() === "" ? Settings.routines
        : typed === "" ? [] : Settings.routines.filter(r => Logic.plainName(r.name).includes(typed) || typed === Logic.plainName(r.name))
    // Typing the start of its name is enough, anything longer is a question.
    readonly property int sure: typed.length > 1 ? routines.findIndex(r => Logic.plainName(r.name).startsWith(typed)) : -1
    readonly property int chosen: at >= 0 && at < routines.length ? at : sure

    Component.onCompleted: {
        field.forceActiveFocus();
        Ollama.warm();
    }
    function close() { Ui.quick = false; }
    function start(name) {
        close();
        Routines.run(name);
    }
    function send() {
        if (chosen >= 0) {
            start(routines[chosen].name);
            return;
        }
        if (field.text.trim() === "" || Ollama.busy)
            return;
        // A new question every time you open the box. The old chat is saved.
        if (!asked)
            Ollama.clear();
        if (Ollama.ask(field.text)) {
            asked = true;
            field.text = "";
        }
    }

    TapHandler { onTapped: point => { if (!box.contains(box.mapFromItem(null, point.position.x, point.position.y))) win.close(); } }

    Rectangle {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        // Always in the middle, also while an answer makes it grow.
        y: Math.max(90, Math.round((parent.height - height) / 2))
        width: Math.min(620, parent.width - 40)
        height: 64 + (below.visible ? below.height + 14 : 0)
        radius: 24
        color: Theme.panel
        border.width: 1
        border.color: Theme.raised
        Behavior on height { Spring { duration: 260 } }

        Loader {
            id: rider
            x: 26
            y: item ? -item.cell * 26 : 0
            active: Settings.mascot !== "none"
            sourceComponent: Mascot { pose: "sit" }
        }

        Icon { x: 22; y: 22; name: "spark"; size: 20; color: Theme.accent }
        Field {
            id: field
            x: 56
            width: parent.width - 132
            height: 64
            font.pixelSize: Theme.px(18)
            hint: Ollama.busy ? "Answering..." : win.asked ? "Ask more, or Esc to close" : "Ask " + Persona.name + ", or name a routine"
            onTextChanged: win.at = -1
            onAccepted: win.send()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    if (text !== "") text = "";
                    else win.close();
                } else if (event.key === Qt.Key_Down && win.routines.length > 0) {
                    win.at = (win.chosen + 1) % win.routines.length;
                } else if (event.key === Qt.Key_Up && win.routines.length > 0) {
                    win.at = (win.chosen <= 0 ? win.routines.length : win.chosen) - 1;
                } else {
                    return;
                }
                event.accepted = true;
            }
        }
        IconButton {
            anchors.right: parent.right
            anchors.rightMargin: 14
            y: 14
            width: 36
            height: 36
            idle: Theme.raised
            icon: Ollama.busy ? "stop" : win.chosen >= 0 ? "play" : "send"
            iconSize: 15
            onClicked: Ollama.busy ? Ollama.stop() : win.send()
        }

        Item {
            id: below
            x: 16
            y: 64
            width: parent.width - 32
            visible: win.asked || win.routines.length > 0 || !Ollama.ready
            height: win.asked ? talk.height + 44 : Math.max(24, choices.implicitHeight)

            // Your routines
            Column {
                id: choices
                width: parent.width
                visible: !win.asked
                spacing: 4
                Label { visible: !Ollama.ready; width: parent.width; text: "Ollama is off, so only routines work right now."; color: Theme.warn }
                Repeater {
                    model: win.routines.slice(0, 6)
                    Press {
                        id: one
                        required property int index
                        required property var modelData
                        width: choices.width
                        height: 46
                        radius: 14
                        idle: win.chosen === index ? Theme.raised : "transparent"
                        onClicked: win.start(modelData.name)
                        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "play"; size: 15; color: Theme.accent }
                        Label { id: called; x: 40; height: parent.height; font.weight: Font.Bold; text: one.modelData.name }
                        Label { x: called.x + called.implicitWidth + 14; width: parent.width - x - 14; height: parent.height; font.pixelSize: Theme.px(13); text: Routines.words(one.modelData.steps).join(", "); color: Theme.dim; elide: Text.ElideRight }
                    }
                }
            }

            // The answer
            Flickable {
                id: talk
                width: parent.width
                height: Math.min(win.height * 0.46, thread.implicitHeight)
                visible: win.asked
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: thread.implicitHeight
                onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
                onHeightChanged: contentY = Math.max(0, contentHeight - height)
                Column {
                    id: thread
                    width: talk.width
                    spacing: 10
                    Repeater {
                        model: Ollama.messages
                        ChatMessage { wide: talk.width }
                    }
                }
            }
            NamedButton {
                visible: win.asked
                anchors.right: parent.right
                y: talk.height + 8
                height: 32
                size: 13
                idle: "transparent"
                icon: "chat"
                text: "Continue in the panel"
                onClicked: {
                    win.close();
                    if (!Ui.assistant)
                        Ui.toggleAssistant(Ui.focusedScreen());
                }
            }
        }
    }
}
