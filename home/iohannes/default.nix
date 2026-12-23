{ pkgs, ... }:

{
  imports = [
    ./dotfiles
    ./packages
    ./halfmoon/halfmoon.nix
  ];

  programs.home-manager.enable = true;
  halfmoon.user = "Iohannes";
    halfmoon.greeter = {
        enable = true;
        videos = "/home/iohannes/Videos/Wallpaper";
        keyboard = "en";
    };
    services.wlsunset = {
      enable = true;
      sunrise = "06:00";
      sunset = "23:00";

      temperature = {
        day = 6500;
        night = 3500;
      };
    };

  home = {
    stateVersion = "24.05";
    enableNixpkgsReleaseCheck = false;

    username = "iohannes";
    homeDirectory = "/home/iohannes";

    sessionVariables = {
      TERMINAL = "kitty";
      EDITOR = "nvim";
      XDG_SCREENSHOTS_DIR = "$HOME/Pictures/Screenshots";
      STEAM_EXTRA_COMPAT_TOOLS_PATHS =
        "\${HOME}/.steam/root/compatibilitytools.d";
      WLR_NO_HARDWARE_CURSORS = "1";
      NIXOS_OZONE_WL = "1";
      LD_LIBRARY_PATH="/run/opengl-driver/lib:/run/opengl-driver-32/lib";
    };

    pointerCursor = {
      enable = true;
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
    };

  };

  xdg = {
    enable = true;
    mimeApps = {
      enable = true;
        associations.removed = {
            "text/html" = [ "chromium-browser.desktop" ];
            "x-scheme-handler/http" = [ "chromium-browser.desktop" ];
            "x-scheme-handler/https" = [ "chromium-browser.desktop" ];
        };
      defaultApplications = {
        "text/html" = "zen-browser.desktop";
        "x-scheme-handler/http" = "zen-browser.desktop";
        "x-scheme-handler/https" = "zen-browser.desktop";
        "x-scheme-handler/about" = "zen-browser.desktop";
        "x-scheme-handler/unknown" = "zen-browser.desktop";

        "application/pdf" = "org.pwmt.zathura.desktop";
        "application/x-pdf" = "org.pwmt.zathura.desktop";
        "application/postscript" = "org.pwmt.zathura.desktop";
        "application/acrobat" = "org.pwmt.zathura.desktop";
        "application/vnd.pdf" = "org.pwmt.zathura.desktop";
        "text/pdf" = "org.pwmt.zathura.desktop";
        "text/x-pdf" = "org.pwmt.zathura.desktop";
        "application/octet-stream" = "org.pwmt.zathura.desktop";
        "image/bmp" = [ "sxiv.desktop" ];
        "image/gif" = [ "sxiv.desktop" ];
        "image/jpeg" = [ "sxiv.desktop" ];
        "image/jpg" = [ "sxiv.desktop" ];
        "image/pjpeg" = [ "sxiv.desktop" ];
        "image/png" = [ "sxiv.desktop" ];
        "image/tiff" = [ "sxiv.desktop" ];
        "image/webp" = [ "sxiv.desktop" ];
        "image/x-bmp" = [ "sxiv.desktop" ];
        "image/x-gray" = [ "sxiv.desktop" ];
        "image/x-icns" = [ "sxiv.desktop" ];
        "image/x-ico" = [ "sxiv.desktop" ];
        "image/x-pcx" = [ "sxiv.desktop" ];
        "image/x-png" = [ "sxiv.desktop" ];
        "image/x-portable-anymap" = [ "sxiv.desktop" ];
        "image/x-portable-bitmap" = [ "sxiv.desktop" ];
        "image/x-portable-graymap" = [ "sxiv.desktop" ];
        "image/x-portable-pixmap" = [ "sxiv.desktop" ];
        "image/x-xbitmap" = [ "sxiv.desktop" ];
        "image/x-xpixmap" = [ "sxiv.desktop" ];
      };
    };
    userDirs = {
      enable = true;
      createDirectories = true;
      desktop = null;
      music = null;
      publicShare = null;
      templates = null;
      setSessionVariables = false;
    };
  };
}

