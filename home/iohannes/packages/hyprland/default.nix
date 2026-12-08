{ pkgs, ...}:
{
  imports = [
    ./monitors.nix
    ./start-up.nix
    ./environment.nix
    ./general.nix 
    ./rules.nix
    ./decorations.nix
    ./animations.nix
    ./binds.nix
    ./plugins.nix
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;
    configType = "lua";
    xwayland.enable = true;
    systemd.enable = false;
  };
}
