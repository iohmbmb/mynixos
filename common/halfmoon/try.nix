# Only for try.sh: the tools and fonts, without installing them.
{ pkgs ? import <nixpkgs> { } }:
pkgs.mkShell {
  packages = with pkgs; [
    quickshell
    kitty
    brightnessctl
    ddcutil
    wl-clipboard
    cliphist
    pipewire # moves apps between devices
    hyprsunset
    wf-recorder
    grim
    slurp
    hyprpicker
    glib # moves files to the Trash
    xdg-utils # opens files
    udisks # USB drives
  ];
  # Video for the login screen.
  shellHook = ''
    export NIXPKGS_QT6_QML_IMPORT_PATH="${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtQmlPrefix}:$NIXPKGS_QT6_QML_IMPORT_PATH"
    export QT_PLUGIN_PATH="${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtPluginPrefix}:$QT_PLUGIN_PATH"
  '';
  FONTCONFIG_FILE = pkgs.makeFontsConf {
    fontDirectories = [
      (pkgs.google-fonts.override { fonts = [ "Figtree" "IBMPlexMono" ]; })
      pkgs.dejavu_fonts
    ];
  };
}
