{lib, ...}:
{
  wayland.windowManager.hyprland.settings = {
    window_rule = [
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"kitty\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"kitty\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"zen\"}, workspace = 2}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"discord\"}, workspace = 2}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"discord\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"discord\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"ticktick\"}, workspace = 1}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"ticktick\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"ticktick\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.kiwix.desktop\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.kiwix.desktop\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.keepassxc.KeePassXC\"}, workspace = 2}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.keepassxc.KeePassXC\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.keepassxc.KeePassXC\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.gnome.Calendar\"}, workspace = 1}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.gnome.Calendar\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.gnome.Calendar\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.gnome.Calendar\"}, size = {1375, 868}}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"Aseprite\"}, tile = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"Godot\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.qbittorrent.qBittorrent\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"org.qbittorrent.qBittorrent\"}, center = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"PureRef\"}, float = true}")
                ];
            }
            {
                _args = [
                    (lib.generators.mkLuaInline "{match = {class = \"steam\", title = \"Friends List\"}, float = true}")
                ];
            }
    ];
  };
}
