import QtQuick
import Quickshell
import Quickshell.Wayland

// The login screen. greetd starts it before anyone is logged in.
ShellRoot {
    GreetLogin { id: session }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool main: Ui.isMain(modelData.name)
            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "#000000"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "halfmoon-greeter"
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            GreetFace {
                anchors.fill: parent
                login: session
                main: win.main
            }
        }
    }
}
