pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Hyprland 0.55 moved to Lua, which changed how commands are written.
Singleton {
    id: root

    function send(lua, classic) { Hyprland.dispatch(Hyprland.usingLua ? lua : classic); }

    // Shows a workspace on the given screen, bringing it over if needed.
    function show(id, monitor) {
        const there = Hyprland.workspaces.values.find(w => w.id === id);
        send('hl.dsp.focus({ monitor = "' + monitor + '" })', "focusmonitor " + monitor);
        if (there && there.monitor && there.monitor.name !== monitor)
            send('hl.dsp.workspace.move({ workspace = ' + id + ', monitor = "' + monitor + '" })',
                 "moveworkspacetomonitor " + id + " " + monitor);
        send("hl.dsp.focus({ workspace = " + id + " })", "workspace " + id);
    }
    function logOut() { send("hl.dsp.exit()", "exit"); }
}
