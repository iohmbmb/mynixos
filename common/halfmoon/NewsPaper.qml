import QtQuick

// What goes in your paper.
Column {
    id: root
    property string subject: "World"   // of a paper you add
    property string word: ""
    spacing: 18

    Label { font.pixelSize: Theme.px(22); font.weight: Font.Bold; text: "Your paper" }
    ToggleRow { width: parent.width; text: "A paper every day"; on: News.on; onFlipped: News.set({ off: News.on }) }
    Column {
        width: parent.width
        spacing: 8
        Heading { text: "What goes in it" }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: ["World", "France", "Tech", "Something good", "Science", "Business", "Culture", "Sport"]
                TextButton {
                    required property string modelData
                    active: News.subjects.includes(modelData)
                    text: modelData
                    onClicked: News.subject(modelData, !active)
                }
            }
        }
    }
    Row {
        spacing: 30
        Column {
            spacing: 8
            Heading { text: "Stories, at most" }
            Row {
                spacing: 6
                Repeater {
                    model: [3, 5, 7]
                    TextButton { required property int modelData; active: News.many === modelData; text: String(modelData); onClicked: News.set({ many: modelData }) }
                }
            }
        }
        Column {
            spacing: 8
            Heading { text: "Ready from" }
            TimeBox { width: 150; at: News.at; onMoved: m => News.set({ at: (m + 1440) % 1440 }) }
        }
    }
    Column {
        spacing: 8
        Heading { text: "Show the background" }
        Row {
            spacing: 6
            Repeater {
                model: [["always", "Always"], ["new", "New stories only"], ["never", "Never"]]
                TextButton { required property var modelData; active: News.background === modelData[0]; text: modelData[1]; onClicked: News.set({ background: modelData[0] }) }
            }
        }
    }
    Column {
        width: parent.width
        spacing: 8
        Heading { text: "Written by" }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: [""].concat(Cloud.saved.filter(s => Settings.cloudModels[s] && Cloud.find(s)))
                TextButton { required property string modelData; active: News.writer === modelData; text: modelData === "" ? "This computer" : Cloud.find(modelData)?.name ?? ""; onClicked: News.set({ writer: modelData }) }
            }
        }
        Label { visible: News.writer !== ""; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: "It gets the articles and what you ask about them, nothing else of yours." }
    }
    Column {
        width: parent.width
        spacing: 8
        Heading { text: "Where it comes from" }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: News.papers
                TextButton {
                    id: one
                    required property var modelData
                    readonly property bool own: (News.mine.added ?? []).some(p => p.url === modelData.url)
                    height: 32
                    size: 13
                    width: implicitWidth + (own ? 20 : 0)
                    active: News.used.some(p => p.url === modelData.url)
                    border.width: News.broken[modelData.url] ? 2 : 0
                    border.color: Theme.warn
                    text: modelData.name
                    onClicked: News.usePaper(modelData.url, !active)
                    IconButton { visible: one.own; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; icon: "x"; iconSize: 10; onClicked: News.dropPaper(one.modelData.url) }
                }
            }
        }
        Label {
            readonly property var bad: News.papers.filter(p => News.broken[p.url])
            visible: bad.length > 0
            width: parent.width
            wrapMode: Text.Wrap
            font.pixelSize: Theme.px(13)
            color: Theme.warn
            text: bad.map(p => p.name + ": " + News.broken[p.url]).join("\n")
        }
        Rectangle {
            width: parent.width
            height: 42
            radius: 12
            color: Theme.raised
            Field { id: field; x: 14; width: parent.width - 54; height: parent.height; hint: "Add the address of a paper"; onAccepted: root.add() }
            IconButton { anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; icon: "plus"; iconSize: 14; onClicked: root.add() }
        }
        Flow {
            visible: field.text !== ""
            width: parent.width
            spacing: 4
            Repeater {
                model: News.subjects
                TextButton { required property string modelData; height: 30; size: 13; active: root.subject === modelData; text: modelData; onClicked: root.subject = modelData }
            }
        }
        Label { visible: root.word !== ""; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: Theme.px(13); color: Theme.dim; text: root.word }
    }
    Column {
        width: parent.width
        spacing: 8
        Label { visible: News.state_ !== ""; width: parent.width; wrapMode: Text.Wrap; color: Theme.dim; text: News.state_ }
        TextButton { text: News.phase !== "" ? "Stop" : News.day === "" ? "Make one now" : "Make a new one now"; onClicked: News.phase !== "" ? News.stop() : News.make() }
    }
    function add() {
        const subject = News.subjects.includes(root.subject) ? root.subject : News.subjects[0] ?? "World";
        word = "Looking...";
        News.add(field.text, subject, problem => {
            word = problem;
            if (problem === "")
                field.text = "";
        });
    }
}
