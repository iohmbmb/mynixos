import QtQuick
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland

// The lock itself. Until your password has opened it once, every lock is a
// practice one that lets go after 30 seconds, so a mistake cannot shut you out.
Scope {
    id: root

    property string typed: ""
    property bool busy: false
    property bool wrong: false
    property bool opening: false
    property bool practice: false
    property string message: ""

    Binding { target: Ui; property: "locked"; value: session.locked }

    function lock() { begin(!Settings.lockProven); }
    function practise() { begin(true); }
    function begin(asPractice) {
        if (session.locked)
            return;
        practice = asPractice;
        typed = "";
        busy = false;
        wrong = false;
        opening = false;
        message = "";
        Ui.close();
        Ui.overview = "";
        session.locked = true;
    }
    function edit(text) {
        if (busy || opening)
            return;
        typed = text;
        wrong = false;
        message = "";
    }
    function submit() {
        if (busy || opening || typed === "")
            return;
        busy = true;
        if (!pam.start())
            fail("Could not start the password check");
    }
    function fail(why) {
        busy = false;
        typed = "";
        message = why;
        wrong = true;
    }
    function open() {
        busy = false;
        typed = "";
        opening = true;
        release.start();
    }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: if (responseRequired) respond(root.typed)
        onCompleted: result => {
            if (root.opening || !session.locked)
                return;
            if (result === PamResult.Success) {
                Settings.lockProven = true;
                root.open();
            } else {
                root.fail(result === PamResult.Failed ? "Wrong password, try again" : "The password check failed, try again");
            }
        }
    }
    // Lets the circle finish opening before the desktop comes back.
    Timer {
        id: release
        interval: 520
        onTriggered: {
            session.locked = false;
            root.opening = false;
        }
    }
    Timer {
        running: session.locked && root.practice
        interval: 30000
        onTriggered: {
            if (pam.active)
                pam.abort();
            root.open();
        }
    }

    WlSessionLock {
        id: session
        WlSessionLockSurface {
            id: surface
            color: "#000000"
            LockFace {
                anchors.fill: parent
                lock: root
                main: (surface.screen?.name ?? "") === Ui.mainScreen
            }
        }
    }
}
