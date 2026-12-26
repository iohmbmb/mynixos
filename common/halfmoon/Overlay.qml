import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Everything that floats above your windows on one screen: the bar, the half
// moon and the drawers. Clicks pass through wherever nothing is drawn.
PanelWindow {
    id: win

    required property var modelData
    readonly property string name: modelData.name
    readonly property bool main: Ui.isMain(name)
    readonly property bool compact: width < 1500
    readonly property string panel: Ui.screen === name ? Ui.panel : ""
    readonly property bool chatting: Ui.assistant && Ui.assistantScreen === name

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "halfmoon"
    WlrLayershell.keyboardFocus: panel === "launcher" || panel === "wallpaper" ? WlrKeyboardFocus.Exclusive
        // The on-screen keyboard types into whatever has the focus, so in tablet
        // mode an open assistant holds on to it.
        : (chatting || moon.typing || panel === "center" || panel === "weather") && Touch.tablet ? WlrKeyboardFocus.Exclusive
        : chatting || moon.typing || panel === "center" || panel === "weather" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // The assistant takes the keyboard when it opens and keeps it, wherever the
    // mouse goes, until you click somewhere else. A click in it takes it back.
    HyprlandFocusGrab {
        id: keyboard
        windows: [win]
        onCleared: moon.leave()
    }
    // The same for a name you type in the calendar of the half moon.
    readonly property bool moonTyping: moon.typing
    onMoonTypingChanged: keyboard.active = (moonTyping || chatting) && !Touch.tablet
    onChattingChanged: keyboard.active = chatting && !Ui.carrying && !Touch.tablet
    Connections {
        target: Ui
        function onLetGo() { keyboard.active = false; }
    }

    // While a panel is open the whole screen listens, so a click outside closes it.
    mask: panel !== "" ? everything : pieces
    Region {
        id: everything
        item: backdrop
    }
    Region {
        id: pieces
        Region { item: leftBar }
        Region { item: rightBar }
        Region { item: moon }
        Region { item: assistant }
        Region { item: edge }
    }

    // Nival walks between these, see Stroll.qml.
    readonly property var spots: ({ left: leftBar.x + leftBar.width, right: rightBar.x, moon: { x: moon.x, w: moon.width, h: moon.height } })
    onSpotsChanged: Pal.place(name, spots)
    Component.onCompleted: Pal.place(name, spots)

    function covered(p) {
        return [leftBar, rightBar, moon, assistant, leftDrawer, rightDrawer, bottomDrawer].some(i =>
            i.visible && p.x >= i.x && p.x <= i.x + i.width && p.y >= i.y && p.y <= i.y + i.height);
    }

    Item {
        id: backdrop
        anchors.fill: parent
        TapHandler {
            enabled: win.panel !== ""
            onTapped: point => { if (!win.covered(point.position)) Ui.close(); }
        }
    }

    LeftBar {
        id: leftBar
        x: 8
        y: Theme.barTop
        screenName: win.name
        panel: win.panel
        chatting: win.chatting
    }
    RightBar {
        id: rightBar
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: Theme.barTop
        screenName: win.name
        panel: win.panel
        main: win.main
        room: win.width
    }

    SideDrawer {
        id: leftDrawer
        edge: "left"
        current: win.panel
        panels: ({ workspaces: workspacesPanel, weather: weatherPanel })
    }
    SideDrawer {
        id: rightDrawer
        edge: "right"
        current: win.panel
        panels: ({ system: systemPanel, sound: soundPanel, light: lightPanel, bluetooth: bluetoothPanel,
            network: networkPanel, battery: batteryPanel, center: centerPanel })
    }
    Component { id: workspacesPanel; WorkspacesPanel { screenName: win.name } }
    Component { id: weatherPanel; WeatherPanel {} }
    Component { id: systemPanel; SystemPanel {} }
    Component { id: soundPanel; SoundPanel {} }
    Component { id: lightPanel; LightPanel {} }
    Component { id: bluetoothPanel; BluetoothPanel {} }
    Component { id: networkPanel; NetworkPanel {} }
    Component { id: batteryPanel; BatteryPanel {} }
    Component { id: centerPanel; CenterPanel {} }

    Assistant {
        id: assistant
        open: win.chatting
        y: 66
        height: parent.height - 96 - Touch.room
        onTouched: keyboard.active = !Touch.tablet
    }

    BottomDrawer {
        id: bottomDrawer
        anchors.horizontalCenter: parent.horizontalCenter
        panel: win.panel
        limit: win.width - 60
    }
    Item {
        id: edge
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: Config.hotEdge ? 400 : 0
        height: Config.hotEdge ? 2 : 0
        HoverHandler {
            enabled: Config.hotEdge
            onHoveredChanged: if (hovered && win.panel === "") Ui.toggle("launcher", win.name)
        }
    }

    HalfMoon {
        id: moon
        anchors.horizontalCenter: parent.horizontalCenter
        compact: win.compact
        main: win.main
    }
}
