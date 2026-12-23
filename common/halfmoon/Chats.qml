pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Saved conversations with the assistant, on this computer only.
Singleton {
    id: root

    readonly property var list: file.chats      // newest first: { id, title, time, rows, turns }
    readonly property int most: 100

    function find(id) { return file.chats.find(c => c.id === id) ?? null; }
    function save(id, title, rows, turns) {
        const one = { id: id, title: title, time: Date.now(), rows: rows, turns: turns };
        file.chats = [one].concat(file.chats.filter(c => c.id !== id)).slice(0, most);
    }
    function remove(id) { file.chats = file.chats.filter(c => c.id !== id); }
    function removeAll() { file.chats = []; }

    FileView {
        id: view
        path: Quickshell.statePath("chats.json")
        printErrors: false
        blockLoading: true
        onAdapterUpdated: later.restart()
        JsonAdapter {
            id: file
            property var chats: []
        }
    }
    Timer {
        id: later
        interval: 300
        onTriggered: view.writeAdapter()
    }
}
