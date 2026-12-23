import QtQuick

// The house curve: quick, a small overshoot, then still.
NumberAnimation {
    duration: 360
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.3, 1.25, 0.5, 1, 1, 1]
}
