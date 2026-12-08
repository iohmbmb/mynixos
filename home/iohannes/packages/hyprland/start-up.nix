{lib, ...}:
{
  wayland.windowManager.hyprland.settings = {
    on = {
        _args = [
            "hyprland.start"
            (lib.generators.mkLuaInline "function()  
            hl.exec_cmd(\"swww-daemon\")
            hl.exec_cmd(\"bash ~/.config/start-process/start.sh\")
            hl.exec_cmd(\"bash ~/.config/wallpaper/random_wallpaper_multi.sh\")
            hl.exec_cmd(\"iio-hyprland\")
            hl.exec_cmd(\"mullvad-vpn\")
            hl.exec_cmd(\"ticktick\") \nend")
        ];
    };
  };
}
