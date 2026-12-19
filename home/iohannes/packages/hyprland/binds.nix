{lib, ...}:

{
  wayland.windowManager.hyprland.settings = {

    mod = {_var = "SUPER";};
    term = {_var = "kitty";};
    menu = {_var = "rofi -show drun";};

    bind = [
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + RETURN\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"kitty\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + Q\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.close()")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + F\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.fullscreen()")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + V\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.float()")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + P\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"poweroff\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + W\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"zen\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + T\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"ticktick\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + W\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"~/.config/wallpaper/random_wallpaper_multi.sh\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SPACE\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"rofi -show drun\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + D\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"discord\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + K\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"keepassxc\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + U\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"unityhub\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + G\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"godot\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + O\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"obsidian\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + S\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"kitty wiremix\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + B\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"blender\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + B\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"kitty bluetuith\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + S\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"hyprshot -m region\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + R\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"~/.config/screen-record/start-record.sh\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + X\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"~/.config/screen-record/stop-record.sh\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + C\"")
                    (lib.generators.mkLuaInline "hl.dsp.exec_cmd(\"gnome-calendar\")")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + left\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"l\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + right\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"r\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + up\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"u\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + down\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({direction = \"d\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + left\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"l\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + right\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"r\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + up\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"u\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + down\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({direction = \"d\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 1\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"1\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 2\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"2\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 3\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"3\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 4\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"4\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 5\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"5\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 6\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"6\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 7\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"7\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 8\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"8\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 9\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"9\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + 0\"")
                    (lib.generators.mkLuaInline "hl.dsp.focus({workspace = \"0\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 1\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"1\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 2\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"2\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 3\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"3\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 4\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"4\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 5\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"5\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 6\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"6\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 7\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"7\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 8\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"8\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 9\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"9\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + SHIFT + 0\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.move({workspace = \"0\"})")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + mouse:272\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.drag()")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "mod .. \" + mouse:273\"")
                    (lib.generators.mkLuaInline "hl.dsp.window.resize()")
                ];
            }
    ];
  };
}
