import QtQuick

// Dates of one month, Monday first.
QtObject {
    property date today: new Date()
    property int shift: 0
    property date chosen: today

    readonly property date first: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property int rows: Math.max(5, Math.ceil((lead + days) / 7))
    readonly property string title: first.toLocaleDateString(Qt.locale("en_GB"), "MMMM yyyy")
    readonly property string chosenTitle: chosen.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")

    function day(index) { return new Date(first.getFullYear(), first.getMonth(), index - lead + 1); }
    function inside(index) { return index >= lead && index < lead + days; }
    function same(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate(); }
    function reset() {
        shift = 0;
        chosen = today;
    }
}
