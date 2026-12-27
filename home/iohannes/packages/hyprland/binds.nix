{lib, ...}:

{
  wayland.windowManager.hyprland.settings = {

    mod = {_var = "SUPER";};
    term = {_var = "kitty";};

    bind = [
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + RETURN\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"kitty\")")
                    {description = "Terminal";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + Q\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.close()")
                    {description = "Close Window";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + F\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.fullscreen()")
                    {description = "Fullscreen";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + V\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.float()")
                    {description = "Toggle float mode";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + P\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"poweroff\")")
                    {description = "Power Off";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + W\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"zen\")")
                    {description = "Zen Browser";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + T\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"ticktick\")")
                    {description = "TickTick";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + D\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"discord\")")
                    {description = "Discord";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + K\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"keepassxc\")")
                    {description = "KeePassXC";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + U\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"unityhub\")")
                    {description = "Unity Hub";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + G\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"godot\")")
                    {description = "Godot";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + O\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"obsidian\")")
                    {description = "Obsidian";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + B\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"blender\")")
                    {description = "Blender";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + S\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprshot -m region\")")
                    {description = "Screenshot";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + left\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"l\"})")
                    {description = "Move Focus Left";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + right\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"r\"})")
                    {description = "Move Focus Right";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + up\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"u\"})")
                    {description = "Move Focus Up";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + down\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"d\"})")
                    {description = "Move Focus Down";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + left\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"l\"})")
                    {description = "Move Window Left";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + right\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"r\"})")
                    {description = "Move Window Right";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + up\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"u\"})")
                    {description = "Move Window Up";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + down\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"d\"})")
                    {description = "Move Window Down";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 1\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"1\"})")
                    {description = "Focus Workspace 1";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 2\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"2\"})")
                    {description = "Focus Workspace 2";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 3\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"3\"})")
                    {description = "Focus Workspace 3";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 4\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"4\"})")
                    {description = "Focus Workspace 4";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 5\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"5\"})")
                    {description = "Focus Workspace 5";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 6\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"6\"})")
                    {description = "Focus Workspace 6";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 7\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"7\"})")
                    {description = "Focus Workspace 7";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 8\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"8\"})")
                    {description = "Focus Workspace 8";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 9\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"9\"})")
                    {description = "Focus Workspace 9";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 0\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"0\"})")
                    {description = "Focus Workspace 0";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 1\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"1\"})")
                    {description = "Move to Workspace 1";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 2\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"2\"})")
                    {description = "Move to Workspace 2";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 3\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"3\"})")
                    {description = "Move to Workspace 3";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 4\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"4\"})")
                    {description = "Move to Workspace 4";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 5\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"5\"})")
                    {description = "Move to Workspace 5";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 6\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"6\"})")
                    {description = "Move to Workspace 6";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 7\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"7\"})")
                    {description = "Move to Workspace 7";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 8\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"8\"})")
                    {description = "Move to Workspace 8";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 9\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"9\"})")
                    {description = "Move to Workspace 9";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 0\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"0\"})")
                    {description = "Move to Workspace 0";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + mouse:272\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.drag()")
                    {description = "Drag Window";}
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + mouse:273\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.resize()")
                    {description = "Resize Window";}
                ];
            }
    ];
  };
}
