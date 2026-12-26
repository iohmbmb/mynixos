import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

// Asks for your password when an app needs admin rights. What you type goes
// straight to the system's own check and is forgotten at once.
Scope {
    id: root

    PolkitAgent { id: agent }
    readonly property var flow: agent.flow
    readonly property bool open: agent.isActive && flow !== null
    // Halfmoon asked for it itself, so it can say it better. The system names the
    // action, so nothing else can borrow these words.
    readonly property bool ours: (flow?.actionId ?? "") === "org.halfmoon.versions" && Versions.title !== ""

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            readonly property string on: Touch.tablet ? Touch.screen : Ui.focusedScreen()
            screen: Quickshell.screens.find(s => s.name === on) ?? Quickshell.screens[0]
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: Qt.alpha("#000000", 0.5)
            // Under the on-screen keyboard, which sits on the overlay layer.
            WlrLayershell.layer: Touch.tablet ? WlrLayer.Top : WlrLayer.Overlay
            WlrLayershell.namespace: "halfmoon-password"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            Component.onCompleted: {
                secret.forceActiveFocus();
                if (Touch.tablet)
                    Touch.showKeyboard();
            }
            Component.onDestruction: if (Touch.tablet) Touch.hideKeyboard()

            function send() {
                if (!root.flow?.isResponseRequired || secret.text === "")
                    return;
                const text = secret.text;
                secret.text = "";
                root.flow.submit(text);
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height - Touch.room - height) / 2
                width: 440
                height: sheet.implicitHeight + 48
                radius: 26
                color: Theme.panel
                Column {
                    id: sheet
                    x: 24
                    y: 24
                    width: 392
                    spacing: 14
                    Row {
                        spacing: 12
                        Rectangle {
                            width: 42
                            height: 42
                            radius: 21
                            color: Theme.accent
                            Icon { anchors.centerIn: parent; name: "key"; size: 21; color: Theme.ink }
                        }
                        Label { height: 42; text: root.ours ? Versions.title : "Admin rights needed"; font.pixelSize: Theme.px(18); font.weight: Font.Bold }
                    }
                    Label {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        maximumLineCount: 6
                        elide: Text.ElideRight
                        lineHeight: 1.2
                        text: root.ours ? Versions.detail : root.flow?.message ?? ""
                    }
                    Label {
                        width: parent.width
                        visible: !root.ours
                        mono: true
                        font.pixelSize: Theme.px(12)
                        text: root.flow?.actionId ?? ""
                        color: Theme.dim
                        elide: Text.ElideMiddle
                    }
                    Rectangle {
                        width: parent.width
                        height: 50
                        radius: 14
                        color: Theme.deep
                        border.width: root.flow?.failed ? 2 : 0
                        border.color: Theme.warn
                        Field {
                            id: secret
                            x: 16
                            width: parent.width - 32
                            height: parent.height
                            hint: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            onAccepted: win.send()
                            Keys.onEscapePressed: root.flow?.cancelAuthenticationRequest()
                        }
                    }
                    Label {
                        width: parent.width
                        visible: text !== ""
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.px(13)
                        text: root.flow?.supplementaryMessage || (root.flow?.failed ? "Wrong password, try again." : "")
                        color: root.flow?.failed || root.flow?.supplementaryIsError ? Theme.warn : Theme.dim
                    }
                    Row {
                        spacing: 8
                        TextButton { width: 192; height: 42; text: "Cancel"; onClicked: root.flow?.cancelAuthenticationRequest() }
                        TextButton { width: 192; height: 42; active: secret.text !== ""; text: root.flow?.isResponseRequired ? "Allow" : "Checking..."; onClicked: win.send() }
                    }
                }
            }
        }
    }
}
