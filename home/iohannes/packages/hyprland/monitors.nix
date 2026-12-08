{osConfig, lib, ...}:
{
  wayland.windowManager.hyprland.settings = {
    monitor = (
      if (osConfig.networking.hostName == "aegis") then [
                {
                    _args = [
                        (lib.generators.mkLuaInline "{output = \"HDMI-A-1\", mode = \"2560x1440@60Hz\", position = \"2560x0\", scale = 1}")
                    ];
                }
                {
                    _args = [
                        (lib.generators.mkLuaInline "{output = \"HDMI-A-2\", mode = \"2560x1440@60Hz\", position = \"auto\", scale = 1}")
                    ];
                }
      ] else if (osConfig.networking.hostName == "sybils") then [
                {
                    _args = [
                        (lib.generators.mkLuaInline "{output = \"eDP-1\", mode = \"preferred\", position = \"auto\", scale = 1.25}")
                    ];
                }
        ] else []
    );
  };
}
