{lib, ...}:
{
  wayland.windowManager.hyprland.settings = {
    on = {
        _args = [
            "hyprland.start"
            (lib.generators.mkLuaInline "function()  
            hl.exec_cmd(\"swww-daemon\")
            hl.exec_cmd(\"iio-hyprland\")
            hl.exec_cmd(\"mullvad-vpn\") \nend")
        ];
    };
  };
}
