{
    wayland.windowManager.hyprland.settings = {
        config = {
            general = {
                gaps_in = 5;
                gaps_out = 20;
                border_size = 0;
                #"col.active_border" = "rgba(33ccffee) rgba(00ff99ee) 45deg";
                "col.inactive_border" = "rgba(595959aa)";
                layout = "master";
            };

            input = {
                kb_layout = "us";
                kb_variant = "intl";
                follow_mouse = 1;
                sensitivity = 0;
                touchpad = {
                    natural_scroll = false;
                };
            };

            decoration = {
                rounding = 16;
                rounding_power = 2;
                active_opacity = 1.0;
                inactive_opacity = 0.8;
                dim_inactive = true;
                dim_strength = 0.5;
                shadow = {
                    enabled = true;
                    range = 8;
                    render_power = 3;
                    color = "rgba(1a1a1aee)";
                };

                blur = {
                    enabled = true;
                    size = 7;
                    passes = 2;
                    ignore_opacity = true;
                    #noise = 0.08;
                    contrast = 1.5;
                    brightness = 0.5;
                    xray = false;
                    new_optimizations = true;
                };
            };

            master = {
                new_status = "master";
            };

            misc = {
                force_default_wallpaper = -1;
                disable_hyprland_logo = true;
            };
        };

        device = {
            name = "epic-mouse-v1";
            sensitivity = -0.5;
        };
    };
}
