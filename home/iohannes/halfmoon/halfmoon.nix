# The whole desktop: import this one file on both computers, then set
#   halfmoon.user = "YOU";
# The login screen is off until you set halfmoon.greeter.enable (see greeter.nix).
{ config, lib, pkgs, ... }:
let
  on = lib.mkDefault true;
in
{
  imports = [ ./greeter.nix ];

  options.halfmoon.user = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "Your user name, so the shell may set the brightness of desktop monitors.";
  };

  config = {
    # "qs -c halfmoon" finds it here.
    environment.etc."xdg/quickshell/halfmoon".source = ./.;

    environment.systemPackages = with pkgs; [
      quickshell
      brightnessctl # laptop screen
      ddcutil # desktop monitors
      wl-clipboard
      cliphist # clipboard history
      hyprsunset # night light
      wf-recorder # recording
      grim
      slurp # screenshots
      hyprpicker # colour picker
      glib # moves files to the Trash
      xdg-utils # opens files
      udisks # USB drives
    ];

    fonts.packages = [
      (pkgs.google-fonts.override { fonts = [ "Figtree" "IBMPlexMono" ]; })
    ];

    # Lets ddcutil talk to desktop monitors.
    hardware.i2c.enable = on;
    users.users = lib.mkIf (config.halfmoon.user != null) {
      ${config.halfmoon.user}.extraGroups = [ "i2c" "networkmanager" ];
    };

    # Your own settings win over these.
    hardware.bluetooth.enable = on;
    networking.networkmanager.enable = on;
    security.rtkit.enable = on;
    services.pipewire.enable = on;
    services.pipewire.alsa.enable = on;
    services.pipewire.pulse.enable = on;
    services.upower.enable = on;
    services.udisks2.enable = on;
    # TLP and this one cannot run together. With TLP, only the power modes stop working.
    services.power-profiles-daemon.enable = lib.mkDefault (!config.services.tlp.enable);
  };
}
