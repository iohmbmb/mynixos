{
  wayland.windowManager.hyprland.settings = {
    env = [
            {
                _args = [
                    "XCURSOR_THEME"
                    "Bibata-Modern-Ice"
                ];
            }
            {
                _args = [
                    "XCURSOR_SIZE"
                    "24"
                ];
            }
            {
                _args = [
                    "HYPRCURSOR_THEME"
                    "Bibata-Modern-Ice"
                ];
            }
            {
                _args = [
                    "HYPRCURSOR_SIZE"
                    "24"
                ];
            }
            {
                _args = [
                    "XDG_SESSION_TYPE"
                    "wayland"
                ];
            }
            {
                _args = [
                    "XDG_SESSION_DESKTOP"
                    "Hyprland"
                ];
            }
            {
                _args = [
                    "QT_QPA_PLATFORM"
                    "wayland;xcb"
                ];
            }
            {
                _args = [
                    "QT_WAYLAND_DISABLE_WINDOWDECORATION"
                    "1"
                ];
            }
            {
                _args = [
                    "QT_QPA_PLATFORMTHEME"
                    "qt6ct"
                ];
            }
    ];
  };
}
