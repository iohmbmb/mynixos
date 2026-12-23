import QtQuick
import QtQuick.Effects
import Quickshell.Services.UPower
import Quickshell.Widgets

Item {
    id: root

    required property var lock
    property bool main: true
    property bool arrived: false

    Component.onCompleted: {
        arrived = true;
        input.forceActiveFocus();
    }

    Image {
        id: picture
        anchors.fill: parent
        source: Wallpapers.saved !== "" ? "file://" + Wallpapers.saved : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.width
        sourceSize.height: root.height
        visible: false
        layer.enabled: true
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.deep
    }
    MultiEffect {
        anchors.fill: parent
        source: picture
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: root.arrived ? 1 : 0
        brightness: root.arrived ? -0.06 : 0
        Behavior on blur { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
        Behavior on brightness { NumberAnimation { duration: 550 } }
    }

    // Opening: a sharp circle of the wallpaper grows until it fills the screen.
    ClippingRectangle {
        id: hole
        property real reach: root.lock.opening ? Math.sqrt(root.width * root.width + root.height * root.height) / 2 : 0
        Behavior on reach { NumberAnimation { duration: 480; easing.type: Easing.InOutCubic } }
        anchors.centerIn: parent
        width: reach * 2
        height: reach * 2
        radius: reach
        visible: reach > 0
        color: Theme.deep
        Image {
            anchors.centerIn: parent
            width: root.width
            height: root.height
            source: picture.source
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: root.width
            sourceSize.height: root.height
        }
    }

    // Every screen listens, whichever one has the keyboard.
    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        text: root.lock.typed
        onTextEdited: {
            root.lock.edit(text);
            text = Qt.binding(() => root.lock.typed);
        }
        onAccepted: root.lock.submit()
        Keys.onEscapePressed: root.lock.edit("")
    }

    LockClock {
        visible: !root.main
        anchors.centerIn: parent
        opacity: root.lock.opening ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    Dial {
        visible: root.main
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Touch.tablet ? -160 : 0
        lock: root.lock
        shown: root.arrived
    }

    // In tablet mode there is no other keyboard to type the password with.
    LockKeys {
        visible: Touch.tablet && !root.lock.opening
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - implicitHeight - 24
        width: Math.min(root.width - 48, 980)
        lock: root.lock
    }
    Row {
        visible: root.main && !Touch.tablet
        opacity: root.lock.opening ? 0 : 1
        x: 32
        y: root.height - 78
        spacing: 10
        LockChip { icon: Weather.icon; text: Weather.temperature }
        LockChip {
            visible: UPower.displayDevice?.isLaptopBattery ?? false
            icon: UPower.onBattery ? "bat" : "plug"
            text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "%"
        }
        // Only the number, never what they say.
        LockChip { visible: Notifs.list.length > 0; icon: "bell"; text: Notifs.list.length + " new" }
        LockChip { visible: root.lock.practice; icon: "unlock"; text: "Practice: opens by itself in 30 seconds" }
    }
    PowerButtons {
        visible: root.main && !Touch.tablet
        opacity: root.lock.opening ? 0 : 1
        x: root.width - 32 - width
        y: root.height - 78
    }
}
