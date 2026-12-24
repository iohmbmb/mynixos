import QtQuick
import Quickshell
import "lib/logic.js" as Logic

// Connects a calendar from another service through its .ics address.
Rectangle {
    id: root

    property string service: "Google"
    property string problem: ""
    property bool busy: false
    property string leaving: ""
    readonly property var guides: ({
        Google: { site: "https://calendar.google.com", steps: "On a computer: Settings, then your calendar on the left. Under \"Integrate calendar\", copy the \"Secret address in iCal format\"." },
        Outlook: { site: "https://outlook.live.com/calendar", steps: "Settings, Calendar, Shared calendars. Under \"Publish a calendar\", choose yours with all details, then copy the ICS link." },
        Apple: { site: "https://www.icloud.com/calendar", steps: "Open the calendar's sharing options, turn on \"Public Calendar\" and copy the link." },
        Proton: { site: "https://calendar.proton.me", steps: "All settings, Calendars, then your calendar. Under \"Share with anyone\", create a link and copy it. Proton asks for a paid plan." },
        School: { site: "", steps: "French school holidays, from the ministry of education. Choose your zone." },
        Other: { site: "", steps: "Look for \"ICS\", \"iCal\", \"subscribe\" or \"publish\" in the calendar's settings, and copy the address." }
    })

    visible: false
    color: Qt.alpha("#000000", 0.45)

    function show() {
        problem = "";
        leaving = "";
        address.text = "";
        label.text = "";
        visible = true;
        address.forceActiveFocus();
        Shared.ask();
    }
    function submit() {
        if (busy)
            return;
        busy = true;
        problem = "";
        Agenda.connect(label.text.trim() || service, address.text, why => {
            busy = false;
            problem = why;
            if (why === "") {
                address.text = "";
                label.text = "";
            }
        });
    }

    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.visible = false }
    WheelHandler {}
    // While this is open, the state of the connection stays fresh.
    Timer {
        running: root.visible
        interval: 5000
        repeat: true
        onTriggered: Shared.ask()
    }
    Timer {
        running: root.leaving !== ""
        interval: 4000
        onTriggered: root.leaving = ""
    }

    Rectangle {
        anchors.centerIn: parent
        width: 520
        height: Math.min(parent.height - 30, sheet.implicitHeight + 44)
        radius: 20
        clip: true
        color: Theme.panel
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds }

        Column {
            id: sheet
            x: 22
            y: 18
            width: parent.width - 44
            spacing: 12

            Item {
                width: parent.width
                height: 36
                Heading { anchors.verticalCenter: parent.verticalCenter; text: "Connect a calendar" }
                IconButton { anchors.right: parent.right; icon: "x"; iconSize: 15; onClicked: root.visible = false }
            }
            Row {
                spacing: 6
                Repeater {
                    model: ["Google", "Outlook", "Apple", "Proton", "School", "Other"]
                    TextButton {
                        required property string modelData
                        height: 34
                        size: 13
                        active: root.service === modelData
                        text: modelData
                        onClicked: root.service = modelData
                    }
                }
            }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                text: root.guides[root.service].steps
                color: Theme.dim
            }
            TextButton {
                visible: root.guides[root.service].site !== ""
                height: 34
                size: 13
                text: "Open " + root.service + " Calendar"
                onClicked: Quickshell.execDetached(["xdg-open", root.guides[root.service].site])
            }
            Row {
                visible: root.service === "School"
                spacing: 8
                Repeater {
                    model: ["A", "B", "C"]
                    TextButton {
                        required property string modelData
                        width: 110
                        height: 40
                        text: "Zone " + modelData
                        onClicked: {
                            address.text = "https://fr.ftp.opendatasoft.com/openscol/fr-en-calendrier-scolaire/Zone-" + modelData + ".ics";
                            label.text = "School " + modelData;
                            root.submit();
                        }
                    }
                }
            }
            Rectangle {
                width: parent.width
                height: 46
                radius: 12
                color: Theme.deep
                Field {
                    id: address
                    x: 14
                    width: parent.width - 28
                    height: parent.height
                    hint: "Paste the address here"
                    onAccepted: root.submit()
                    Keys.onEscapePressed: root.visible = false
                }
            }
            Item {
                width: parent.width
                height: 46
                Rectangle {
                    width: parent.width - 130
                    height: parent.height
                    radius: 12
                    color: Theme.deep
                    Field {
                        id: label
                        x: 14
                        width: parent.width - 28
                        height: parent.height
                        hint: "Name, for example Work"
                        onAccepted: root.submit()
                        Keys.onEscapePressed: root.visible = false
                    }
                }
                TextButton {
                    anchors.right: parent.right
                    width: 120
                    height: parent.height
                    active: address.text !== ""
                    text: root.busy ? "Checking..." : "Connect"
                    onClicked: root.submit()
                }
            }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.px(13)
                text: root.problem !== "" ? root.problem : "Keep this address to yourself: anyone who has it can read the calendar."
                color: root.problem !== "" ? Theme.warn : Theme.dim
            }

            Heading { visible: Agenda.feedsOwn.length > 0; text: "Connected" }
            Repeater {
                model: Agenda.feedsOwn
                Rectangle {
                    id: kept
                    required property var modelData
                    readonly property string trouble: Agenda.problems[modelData.name] ?? ""
                    width: sheet.width
                    height: 44
                    radius: 12
                    color: Theme.deep
                    Rectangle { x: 14; y: 17; width: 10; height: 10; radius: 5; color: Agenda.colour(kept.modelData.name) }
                    Label {
                        x: 36
                        width: off.x - x - 8
                        height: parent.height
                        text: kept.modelData.name + (kept.trouble !== "" ? ": " + kept.trouble : "")
                        elide: Text.ElideRight
                    }
                    TextButton {
                        id: off
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        height: 32
                        size: 13
                        idle: "transparent"
                        active: root.leaving === kept.modelData.name
                        text: active ? "Sure?" : "Disconnect"
                        onClicked: {
                            if (active) {
                                root.leaving = "";
                                Agenda.disconnect(kept.modelData.name);
                            } else {
                                root.leaving = kept.modelData.name;
                            }
                        }
                    }
                }
            }

            // The other computer
            Heading { text: "Your computers" }
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                lineHeight: 1.2
                font.pixelSize: Theme.px(13)
                readonly property string bad: Shared.problem !== "" ? Shared.problem : Shared.trouble
                color: bad !== "" || (Shared.sync && !Shared.sync.good) ? Theme.warn : Theme.dim
                text: bad !== "" ? bad + "."
                    : !Shared.sync ? "Looking..."
                    : !Shared.sync.good ? Shared.sync.text + "."
                    : Shared.sync.text + (Shared.others.length > 0 ? ", and its events are here." : ", but its events are not here yet. Choose this computer there too, in the same version of the shell.")
            }
            Repeater {
                model: Shared.sync ? Shared.sync.known : []
                Press {
                    id: other
                    required property var modelData
                    width: parent ? parent.width : 0
                    height: 44
                    radius: 12
                    idle: Theme.deep
                    active: modelData.shares
                    onClicked: {
                        if (Shared.working)
                            return;
                        if (modelData.shares)
                            Shared.leave(modelData.id);
                        else
                            Shared.share(modelData.id, modelData.name);
                    }
                    Label { x: 14; width: parent.width - 170; height: parent.height; text: other.modelData.name; color: other.ink; elide: Text.ElideRight }
                    Label { anchors.right: parent.right; anchors.rightMargin: 14; height: parent.height; font.pixelSize: Theme.px(13); color: other.ink; text: (other.modelData.shares ? "Shares it" : "Share with it") + (other.modelData.on ? "" : ", away") }
                }
            }
            Rectangle {
                visible: Shared.sync !== null && Shared.sync.ready
                width: parent.width
                height: 44
                radius: 12
                color: Theme.deep
                Field {
                    id: theirs
                    x: 14
                    width: parent.width - 28
                    height: parent.height
                    hint: "Not listed? Paste its code and press Enter"
                    onAccepted: {
                        const code = Logic.syncCode(text);
                        if (code === "" || code === Shared.code) {
                            Shared.trouble = code === "" ? "That is not a complete code" : "That is this computer's own code";
                        } else if (!Shared.working) {
                            Shared.share(code, "Other computer");
                            text = "";
                        }
                    }
                }
            }
            TextButton {
                visible: Shared.code !== ""
                height: 34
                size: 13
                text: "Copy this computer's code"
                onClicked: Tools.copy(Shared.code)
            }
        }
    }
}
