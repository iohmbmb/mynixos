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
    function screens(on) { send('hl.dsp.dpms({ action = "' + (on ? "enable" : "disable") + '" })', "dpms " + (on ? "on" : "off")); }
    // Moves a window without following it there.
    function carry(address, id) {
        const w = "address:" + (String(address).startsWith("0x") ? "" : "0x") + address;
        send('hl.dsp.window.move({ workspace = ' + id + ', follow = false, window = "' + w + '" })', "movetoworkspacesilent " + id + "," + w);
    }
    // Turns a screen, and the touch layer on it. 0 upright, then a quarter each.
    function turn(name, by) {
        const m = Hyprland.monitors.values.find(x => x.name === name)?.lastIpcObject;
        if (!m?.width || !/^[\w-]+$/.test(name))
            return;
        const mode = m.width + "x" + m.height + "@" + Number(m.refreshRate).toFixed(2);
        const place = m.x + "x" + m.y;
        if (Hyprland.usingLua)
            Quickshell.execDetached(["hyprctl", "eval", 'hl.monitor({ output = "' + name + '", mode = "' + mode + '", position = "' + place + '", scale = ' + m.scale + ', transform = ' + by + ' })'
                + ' hl.config({ input = { touchdevice = { transform = ' + by + ' }, tablet = { transform = ' + by + ' } } })']);
        else
            Quickshell.execDetached(["hyprctl", "--batch", "keyword monitor " + name + "," + mode + "," + place + "," + m.scale + ",transform," + by
                + " ; keyword input:touchdevice:transform " + by + " ; keyword input:tablet:transform " + by]);
    }
    function logOut() { send("hl.dsp.exit()", "exit"); }
}
