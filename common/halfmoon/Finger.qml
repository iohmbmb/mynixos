import QtQuick

// Tells that a press comes from the touchscreen, which scrolls instead of
// dragging. It goes inside the MouseArea that asks, as that one hears it first.
PointHandler {
    acceptedDevices: PointerDevice.TouchScreen
}
