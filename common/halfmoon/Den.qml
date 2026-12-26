import QtQuick
import Quickshell
import "lib/den.js" as Rooms

// Nival at home. The drawings are in lib/den.js. Drag the furniture about.
Rectangle {
    id: root

    property real room: 600            // how wide it may be
    readonly property real dots: QsWindow.window?.devicePixelRatio ?? 1
    readonly property real cell: Math.max(1, Math.floor(room * dots / Rooms.width)) / dots
    readonly property var here: Rooms.has(Pal.rounds)
    readonly property bool busy: Pal.working
    // Out on your desktop, so not in here.
    readonly property bool inside: Pal.there && !Pal.out

    width: Rooms.width * cell
    height: Rooms.height * cell
    color: "#082630"
    clip: true

    property int beat: 0
    Timer { running: root.visible; interval: 500; repeat: true; onTriggered: root.beat++ }

    Pixels { cell: root.cell; cells: Rooms.room }
    Pixels { cell: root.cell; cells: Rooms.stars(root.beat) }
    // The light of the lantern
    Repeater {
        model: root.here.some(t => t.id === "lantern") ? [34, 26, 18, 10] : []
        Rectangle {
            required property int modelData
            x: (52 - modelData) * root.cell
            y: (20 - modelData) * root.cell
            width: modelData * 2 * root.cell
            height: width
            radius: width / 2
            color: Qt.alpha("#FFD57D", 0.13)
        }
    }

    function spot(t) { return t.fixed ? t.x : Settings.den.spots?.[t.id] ?? t.x; }
    readonly property var desk: here.find(t => t.id === "desk") ?? null
    readonly property var bed: here.find(t => t.id === "cushion") ?? null

    Repeater {
        model: root.here
        Item {
            id: thing
            required property var modelData
            property real moved: 0
            property real above: 0
            // A new thing comes down from the ceiling.
            readonly property bool fresh: Pal.gift === modelData.name.toLowerCase()
            onFreshChanged: if (fresh) fall.restart()
            Component.onCompleted: if (fresh) fall.restart()
            NumberAnimation { id: fall; target: thing; property: "above"; from: 90; to: 0; duration: 900; easing.type: Easing.OutBounce }
            readonly property real at: Math.max(18, Math.min(190, root.spot(modelData) + moved))
            x: Math.round(at) * root.cell
            y: Math.round(modelData.y - above) * root.cell
            z: grip.pressedButtons ? 20 : modelData.z
            Pixels { cell: root.cell; cells: Rooms.draw(thing.modelData.id, root.beat, root.busy) }
            MouseArea {
                id: grip
                x: thing.modelData.box[0] * root.cell
                y: thing.modelData.box[1] * root.cell
                width: thing.modelData.box[2] * root.cell
                height: thing.modelData.box[3] * root.cell
                enabled: !thing.modelData.fixed
                preventStealing: true
                cursorShape: enabled ? (pressedButtons ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.ArrowCursor
                property real from: 0
                onPressed: mouse => from = mapToItem(root, mouse.x, mouse.y).x
                onPositionChanged: mouse => { if (pressedButtons) thing.moved = (mapToItem(root, mouse.x, mouse.y).x - from) / root.cell; }
                onReleased: {
                    const to = thing.at;
                    thing.moved = 0;
                    Pal.put(thing.modelData.id, to);
                }
                onCanceled: thing.moved = 0
            }
        }
    }

    // It works beside you, naps while the timer is paused, and potters about otherwise.
    property real at: 104
    property real to: 104
    property real wait: 2
    property bool petted: false
    readonly property bool nap: Focus.paused
    readonly property real goal: busy ? (desk ? spot(desk) : 104) : nap ? (bed ? spot(bed) : 104) : to
    readonly property bool walking: Math.abs(goal - at) > 1
    Timer {
        running: root.visible && root.inside
        interval: 50
        repeat: true
        onTriggered: {
            if (root.petted)
                return;
            const d = root.goal - root.at;
            if (Math.abs(d) > 1)
                root.at += Math.sign(d) * Math.min(Math.abs(d), 1.3);
            else if ((root.wait -= 0.05) < 0) {
                root.wait = 3 + Math.random() * 5;
                root.to = 24 + Math.random() * 160;
            }
        }
    }
    Timer { id: enough; interval: 1500; onTriggered: root.petted = false }
    Mascot {
        id: body
        readonly property bool settled: !root.walking && !root.petted
        visible: root.inside
        z: 7
        size: across * root.cell
        pose: root.petted ? "pet" : root.walking ? "walk" : root.nap ? "full" : Focus.resting ? "full" : "stand"
        mood: root.nap && settled ? "sleep" : Focus.resting && settled ? "happy" : "ready"
        way: root.walking ? Math.sign(root.goal - root.at) : 0
        x: Math.round(root.at - 14.5) * root.cell
        y: (root.busy && root.desk && settled ? 51 : root.nap && root.bed && settled ? 82 : 88) * root.cell
        TapHandler {
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: {
                root.petted = true;
                enough.restart();
            }
        }
    }
}
