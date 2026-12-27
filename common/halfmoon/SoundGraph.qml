import QtQuick
import Quickshell
import "lib/tone.js" as Curve

// The graph of the mixer: loudness on the left, tone on the right, notes below.
Item {
    id: root
    property var node: null            // the output, as a filled shape
    property var others: []            // thin lines
    property var picked: null

    Rectangle {
        id: plot
        x: 44
        width: parent.width - 88
        height: parent.height - 22
        radius: 4
        color: Theme.deep
        clip: true

        Repeater {
            model: Curve.MARKS
            Rectangle {
                required property var modelData
                x: Math.round(plot.width * Curve.place(modelData[0]))
                width: 1
                height: plot.height
                color: Qt.alpha(Theme.raised, 0.6)
            }
        }
        Repeater {
            model: [-12, -24, -36, -48]
            Rectangle {
                required property int modelData
                y: Math.round(plot.height * Curve.drop(modelData))
                width: plot.width
                height: 1
                color: Theme.raised
            }
        }
        Repeater {
            model: ScriptModel { values: root.node ? [root.node] : [] }
            SoundCurve {
                required property var modelData
                node: modelData
                width: plot.width
                height: plot.height
                filled: true
            }
        }
        Repeater {
            model: ScriptModel { values: root.others }
            SoundCurve {
                required property var modelData
                node: modelData
                z: strong ? 1 : 0
                width: plot.width
                height: plot.height
                strong: modelData === root.picked
            }
        }
        ToneCurve {
            z: 2
            width: plot.width
            height: plot.height
        }
        Label {
            z: 2
            visible: Tone.broken
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - 10
            text: "The tone filter does not start, so the curve changes nothing. Move a dot to try again."
            color: Theme.warn
        }
    }

    component Mark: Label {
        mono: true
        color: Theme.dim
        font.pixelSize: Theme.px(12)
    }
    Repeater {
        model: [0, -12, -24, -36, -48]
        Mark {
            required property int modelData
            width: 36
            y: Math.max(0, plot.height * Curve.drop(modelData) - height / 2)
            horizontalAlignment: Text.AlignRight
            text: Curve.signed(modelData)
        }
    }
    Repeater {
        model: [12, 6, 0, -6, -12]
        Mark {
            required property int modelData
            x: root.width - 36
            y: plot.height * Curve.lift(modelData) - height / 2
            color: Theme.second
            text: Curve.signed(modelData)
        }
    }
    Repeater {
        model: Curve.MARKS
        Mark {
            required property var modelData
            x: plot.x + plot.width * Curve.place(modelData[0]) - width / 2
            y: plot.height + 4
            text: modelData[1]
        }
    }
}
