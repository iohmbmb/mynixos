import QtQuick

// Under the chips: the editor of the one whose arrow you pressed.
Loader {
    id: root
    property string what: ""
    signal done()
    visible: what !== ""
    height: item && what !== "" ? item.implicitHeight : 0
    sourceComponent: what === "" ? null : what === "holidays" ? holidays : tag
    Component { id: holidays; HolidayEditor { onDone: root.done() } }
    Component { id: tag; TagEditor { tag: root.what; onDone: root.done() } }
}
