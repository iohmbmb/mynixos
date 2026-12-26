pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/logic.js" as Logic

// Files as the file manager of the whole desktop: other apps open folders in it,
// show a file in it, and let you choose or save files with it.
Singleton {
    id: root

    // The question of another app: { id, multiple, directory, save, folder, name }
    property var request: null
    property string last: ""           // where you chose something before
    property bool named: false         // "Show in folder" comes here

    function parent(path) { return path.slice(0, path.lastIndexOf("/")) || "/"; }
    function clean(path) { return path.replace(/(.)\/+$/, "$1"); }

    // The answer to "folder": an address or a path, of a folder or a file.
    function open(where) {
        const path = where.startsWith("file:") ? Logic.paths([where])[0] ?? "" : where;
        if (!path.startsWith("/"))
            return false;
        looker.command = ["sh", "-c", '[ -d "$1" ] && echo folder || { [ -e "$1" ] && echo file; }', "_", clean(path)];
        looker.path = clean(path);
        looker.running = true;
        return true;
    }
    Process {
        id: looker
        property string path: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "folder")
                    Ui.openFiles(looker.path, []);
                else if (text.trim() === "file")
                    Ui.openFiles(root.parent(looker.path), [looker.path]);
            }
        }
    }

    function ask(id, multiple, directory, save, path) {
        if (request !== null || !/^[A-Za-z0-9]+$/.test(id))
            return false;
        const full = path.startsWith("/") ? clean(path) : "";
        // When saving, the last part is the name the app suggests.
        request = { id: id, multiple: multiple && !save, directory: directory && !save, save: save,
            folder: save && full !== "" ? parent(full) : full, name: save && full !== "" ? full.split("/").pop() : "" };
        return true;
    }
    function answer(paths) {
        if (request === null)
            return;
        const id = request.id;
        if (paths.length > 0)
            last = request.directory ? paths[0] : parent(paths[0]);
        request = null;
        // One path is one line there, so a name with a line end cannot be passed on.
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/choose.sh"), "answer", id].concat(paths.filter(p => !p.includes("\n"))));
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v halfmoon-filemanager > /dev/null || exit 0; exec halfmoon-filemanager"]
        stdout: SplitParser {
            onRead: line => {
                const words = line.trim().split(" ");
                const paths = Logic.paths(words.slice(1)).map(root.clean);
                if (paths.length === 0)
                    return;
                if (words[0] === "ShowFolders")
                    root.open(paths[0]);
                else
                    Ui.openFiles(root.parent(paths[0]), paths.filter(p => root.parent(p) === root.parent(paths[0])));
            }
        }
    }
}
