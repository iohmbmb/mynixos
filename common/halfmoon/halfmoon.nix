# The whole desktop: import this one file on both computers, then set
#   halfmoon.user = "YOU";
# The login screen is off until you set halfmoon.greeter.enable (see greeter.nix).
{ config, lib, pkgs, ... }:
let
  on = lib.mkDefault true;
  touch = config.halfmoon.touch;
  sync = config.halfmoon.sync;
  me = config.halfmoon.user;
  home = config.users.users.${me}.home;
  # What other apps call. The shell's own version of qs goes first, so both speak
  # the same language.
  chooser = pkgs.writeShellScript "halfmoon-choose" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/$(${pkgs.coreutils}/bin/id -un)/bin:${lib.makeBinPath [ pkgs.quickshell pkgs.coreutils pkgs.zenity ]}:$PATH
    exec ${pkgs.bash}/bin/bash ${./scripts/choose.sh} "$@"
  '';
  # Tells that program to call it. Without this it would start Yazi.
  asks = pkgs.writeText "halfmoon-choose.conf" ''
    [filechooser]
    cmd=${chooser}
    default_dir=$HOME
    create_help_file=0
    open_mode=suggested
    save_mode=suggested
  '';
  # What scripts/versions.sh may use as root, and nothing else.
  versions = pkgs.writeShellScript "halfmoon-versions" ''
    export PATH=${lib.makeBinPath [ config.nix.package pkgs.coreutils pkgs.systemd ]}
    ${builtins.readFile ./scripts/versions.sh}
  '';
  # Home Manager may run one already. Two would fight over the same address.
  own = (config.home-manager.users.${me} or { }).services.syncthing.enable or false;
in
{
  imports = [ ./greeter.nix ];

  options.halfmoon.user = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "Your user name, so the shell may set the brightness of desktop monitors.";
  };

  options.halfmoon.search = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Run SearXNG on this computer, so the assistant can search the web.";
  };

  options.halfmoon.print = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Print, and find printers on the network and by USB.";
  };

  options.halfmoon.files = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Use Files as the file manager of every app: to open folders, and to choose and save files.";
  };

  options.halfmoon.phone = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Link your phone through KDE Connect. It opens ports 1714 to 1764.";
  };

  options.halfmoon.sync = {
    enable = lib.mkEnableOption "sharing your calendar between your computers, through Syncthing";
    devices = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = { desktop = "ABCDEFG-..."; laptop = "HIJKLMN-..."; };
      description = "The code of each computer. The Calendar shows it under Connect a calendar. Use the same list on all of them.";
    };
  };

  options.halfmoon.touch = {
    enable = lib.mkEnableOption "touch gestures and the on-screen keyboard, for a laptop that folds into a tablet";
    module = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = "pinctrl_tigerlake";
      description = ''
        Kernel module the tablet switch needs early. pinctrl_tigerlake is for the
        Framework Laptop 12 with 13th Gen Intel, pinctrl_intel_platform for the one
        with Intel Core Series 3, null for a laptop that needs none.
      '';
    };
  };

  config = {
    # "qs -c halfmoon" finds it here.
    environment.etc."xdg/quickshell/halfmoon".source = ./.;
    # Every option of this very version, for the assistant's NixOS help. The
    # manual pages are made from the same file, so it costs nothing extra.
    environment.etc."halfmoon/options.json" = lib.mkIf (config.documentation.enable && config.documentation.nixos.enable) {
      source = "${config.system.build.manual.optionsJSON}/share/doc/nixos/options.json";
    };

    # Removes versions of NixOS and goes back to one, as root. Every program in it is
    # named by its full place, and the password is asked each time.
    environment.etc."halfmoon/versions".source = versions;

    environment.systemPackages = with pkgs; [
      quickshell
      (writeTextDir "share/polkit-1/actions/org.halfmoon.versions.policy" ''
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN" "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
        <policyconfig>
          <action id="org.halfmoon.versions">
            <description>Change the versions of NixOS</description>
            <message>Halfmoon wants to change which versions of NixOS this computer keeps or uses</message>
            <defaults>
              <allow_any>no</allow_any>
              <allow_inactive>no</allow_inactive>
              <allow_active>auth_admin</allow_active>
            </defaults>
            <annotate key="org.freedesktop.policykit.exec.path">${versions}</annotate>
          </action>
        </policyconfig>
      '')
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
      file
      curl # reads web pages
      bubblewrap # the sandbox the assistant writes files in
      (pkgs.poppler-utils or pkgs.poppler_utils) # reads PDFs you give the assistant
      unzip # and Word files
      libarchive # zip files in Files
      ffmpegthumbnailer # pictures of videos there
      jq # searches the lists of packages and options for the assistant
      util-linux # stops the tone filter if the shell ever crashes
      # The moving curves of the mixer.
      (runCommandCC "halfmoon-hear" { } ''
        mkdir -p $out/bin
        $CC -O2 -Wall -o $out/bin/halfmoon-hear ${./scripts/hear.c} -lm
      '')
    ] ++ lib.optionals config.halfmoon.files [
      (makeDesktopItem {
        name = "halfmoon-files";
        desktopName = "Files";
        comment = "Browse your files";
        icon = "system-file-manager";
        exec = "${chooser} open %u";
        mimeTypes = [ "inode/directory" ];
        categories = [ "System" "FileManager" ];
        # The launcher has its own entry.
        noDisplay = true;
      })
      (runCommandCC "halfmoon-filemanager" { nativeBuildInputs = [ pkg-config ]; buildInputs = [ glib ]; } ''
        mkdir -p $out/bin
        $CC -O2 -Wall -o $out/bin/halfmoon-filemanager ${./scripts/filemanager.c} $(pkg-config --cflags --libs gio-2.0)
      '')
    ] ++ lib.optionals touch.enable [
      wvkbd # the on-screen keyboard
      iio-sensor-proxy # which way up it is
      (runCommandCC "halfmoon-touch" { meta.mainProgram = "halfmoon-touch"; } ''
        mkdir -p $out/bin
        $CC -O2 -Wall -o $out/bin/halfmoon-touch ${./scripts/touch.c} -lm
      '')
    ];

    # A folder opens in Files. Your own choice in ~/.config/mimeapps.list wins.
    xdg.mime.defaultApplications = lib.mkIf config.halfmoon.files { "inode/directory" = "halfmoon-files.desktop"; };
    # Apps ask the "portal" to let you choose a file. This one hands it to a script.
    xdg.portal = lib.mkIf config.halfmoon.files {
      enable = on;
      extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser pkgs.xdg-desktop-portal-gtk ];
      config.hyprland = {
        default = lib.mkDefault [ "hyprland" "gtk" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
      };
    };
    # Named outright, or an older ~/.config/xdg-desktop-portal-termfilechooser would
    # go first. The empty line takes the place of the package's own command.
    systemd.user.services.xdg-desktop-portal-termfilechooser = lib.mkIf config.halfmoon.files {
      enableDefaultPath = false;
      serviceConfig.ExecStart = [
        ""
        "${pkgs.xdg-desktop-portal-termfilechooser}/libexec/xdg-desktop-portal-termfilechooser -c ${asks}"
      ];
    };
    # GTK apps only ask the portal when told to.
    environment.sessionVariables.GTK_USE_PORTAL = lib.mkIf config.halfmoon.files "1";

    assertions = [{
      assertion = !sync.enable || me != null;
      message = "halfmoon.sync needs halfmoon.user.";
    }];
    # Only the calendar folder travels, directly between your computers and
    # encrypted. Devices or folders you added to Syncthing yourself stay.
    # If you already run Syncthing, leave halfmoon.sync out: the shell finds it.
    services.syncthing = lib.mkIf (sync.enable && me != null && !own) {
      enable = true;
      user = lib.mkDefault me;
      group = lib.mkDefault config.users.users.${me}.group;
      dataDir = lib.mkDefault home;
      configDir = lib.mkDefault "${home}/.config/syncthing";
      openDefaultPorts = on;
      overrideDevices = lib.mkDefault false;
      overrideFolders = lib.mkDefault false;
      settings.options.urAccepted = lib.mkDefault (-1);
      settings.devices = lib.mapAttrs (_: id: { inherit id; }) sync.devices;
      settings.folders = lib.mkIf (sync.devices != { }) {
        halfmoon-calendar = {
          path = "${home}/.local/share/halfmoon/shared";
          devices = lib.attrNames sync.devices;
        };
      };
    };
    programs.kdeconnect.enable = lib.mkIf config.halfmoon.phone on;
    # Asks for admin rights, see Prompt.qml.
    security.polkit.enable = on;

    # Lets the person at the screen read the touchscreen and the tablet switch,
    # and nothing you type on. The "input" group would open every keyboard.
    services.udev.packages = lib.mkIf touch.enable [
      (pkgs.writeTextDir "lib/udev/rules.d/70-halfmoon-touch.rules" ''
        KERNEL=="event*", SUBSYSTEM=="input", ENV{ID_INPUT_KEYBOARD}!="1", ENV{ID_INPUT_TOUCHSCREEN}=="1", TAG+="uaccess"
        KERNEL=="event*", SUBSYSTEM=="input", ENV{ID_INPUT_KEYBOARD}!="1", ENV{ID_INPUT_SWITCH}=="1", TAG+="uaccess"
      '')
    ];
    hardware.sensor.iio.enable = lib.mkIf touch.enable on;
    boot.initrd.kernelModules = lib.mkIf (touch.enable && touch.module != null) [ touch.module ];
    boot.extraModprobeConfig = lib.mkIf (touch.enable && touch.module != null) "softdep soc_button_array pre: ${touch.module}";

    fonts.packages = [
      (pkgs.google-fonts.override { fonts = [ "Figtree" "IBMPlexMono" ]; })
      (pkgs.noto-fonts-color-emoji or pkgs.noto-fonts-emoji)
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
    # Modern printers need no driver. CUPS finds them through Avahi, or by USB
    # through ipp-usb. An older one may need its driver in services.printing.drivers.
    services.printing = lib.mkIf config.halfmoon.print {
      enable = on;
      # CUPS finds them by itself. This extra program listens to the whole network.
      browsed.enable = lib.mkDefault false;
    };
    services.avahi = lib.mkIf config.halfmoon.print {
      enable = on;
      nssmdns4 = on;
      openFirewall = on;
    };
    services.ipp-usb = lib.mkIf config.halfmoon.print { enable = on; };
    # Only this computer can reach it. The key signs nothing of value here.
    services.searx = lib.mkIf config.halfmoon.search {
      enable = on;
      settings.server = {
        bind_address = lib.mkDefault "127.0.0.1";
        port = lib.mkDefault 8899;
        secret_key = lib.mkDefault (builtins.hashString "sha256" "halfmoon ${config.networking.hostName}");
      };
      settings.search.formats = lib.mkDefault [ "html" "json" ];
    };
    # TLP and this one cannot run together. With TLP, only the power modes stop working.
    services.power-profiles-daemon.enable = lib.mkDefault (!config.services.tlp.enable);
  };
}
