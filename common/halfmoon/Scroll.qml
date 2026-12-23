import QtQuick

// Turns wheel and touchpad movement into single steps: 1 is up, -1 is down.
WheelHandler {
    id: scroll

    property real travelled: 0
    signal step(int direction)

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        travelled += event.angleDelta.y;
        while (Math.abs(travelled) >= 120) {
            const direction = travelled > 0 ? 1 : -1;
            travelled -= direction * 120;
            scroll.step(direction);
        }
    }
}
