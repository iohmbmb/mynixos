# The login screen. halfmoon.nix imports it. To turn it on:
#   halfmoon.greeter = {
#     enable = true;
#     videos = "/home/YOU/Videos/Wallpaper";
#     keyboard = "fr";
#   };
{ config, lib, pkgs, ... }:
let
  cfg = config.halfmoon.greeter;
  hyprland = config.programs.hyprland.package;
  lua = lib.versionAtLeast (lib.getVersion hyprland) "0.55";
  state = "/var/lib/halfmoon-greeter";
  shown = "/run/halfmoon-videos";
  sessions = pkgs.symlinkJoin {
    name = "halfmoon-sessions";
    paths = config.services.displayManager.sessionPackages;
  };

  # Starts your desktop and keeps what it says in ~/.cache/halfmoon-session.log.
  session = pkgs.writeShellScript "halfmoon-session" ''
    mkdir -p "$HOME/.cache"
    log=$HOME/.cache/halfmoon-session.log
    (: > "$log") 2>/dev/null || log=/dev/null
    exec "$@" > "$log" 2>&1
  '';

  info = pkgs.writeText "halfmoon-greeter.json" (builtins.toJSON {
    users = map (name: {
      inherit name;
      title = let d = config.users.users.${name}.description; in if d != "" then d else name;
    }) cfg.users;
    start = "${session}";
    videos = if cfg.videos == null then "" else shown;
    sessions = "${sessions}/share/wayland-sessions";
    session = if config.services.displayManager.defaultSession != null then config.services.displayManager.defaultSession
      else if config.programs.hyprland.withUWSM then "hyprland-uwsm" else "hyprland";
    keyboard = cfg.keyboard + lib.optionalString (cfg.keyboardVariant != "") " (${cfg.keyboardVariant})";
  });
  settings = pkgs.writeTextDir "halfmoon/config.json" (builtins.toJSON cfg.settings);

  # Leaves a mark only when the login went through, then closes Hyprland.
  start = pkgs.writeShellScript "halfmoon-greeter-start" ''
    export HALFMOON_GREETER="$(cat ${info})"
    export PATH="$PATH:/run/current-system/sw/bin"
    export XDG_CONFIG_HOME=${settings} XDG_STATE_HOME=${state} XDG_CACHE_HOME=${state}/cache
    export NIXPKGS_QT6_QML_IMPORT_PATH="${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtQmlPrefix}"
    export QT_PLUGIN_PATH="${pkgs.qt6.qtmultimedia}/${pkgs.qt6.qtbase.qtPluginPrefix}"
    ${lib.getExe' pkgs.quickshell "qs"} -p ${./.}/greeter.qml > ${state}/log 2>&1 && touch "$HALFMOON_DONE"
    ${lib.getExe' hyprland "hyprctl"} dispatch ${if lua then "'hl.dsp.exit()'" else "exit"}
    sleep 1
    kill "$(cat "$HALFMOON_DONE.pid")" 2>/dev/null
  '';

  hyprlandConfig = if lua then
    pkgs.writeText "halfmoon-greeter.lua" ''
      hl.config({
        input = { kb_layout = "${cfg.keyboard}", kb_variant = "${cfg.keyboardVariant}" },
        cursor = { enable_hyprcursor = false },
        misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
        ecosystem = { no_update_news = true, no_donation_nag = true },
      })
      hl.on("hyprland.start", function() hl.exec_cmd("${start}") end)
      ${cfg.extraHyprland}
      pcall(function() hl.config({ misc = { disable_watchdog_warning = true } }) end)
    ''
  else
    pkgs.writeText "halfmoon-greeter.conf" ''
      input {
        kb_layout = ${cfg.keyboard}
        kb_variant = ${cfg.keyboardVariant}
      }
      cursor {
        enable_hyprcursor = false
      }
      misc {
        disable_hyprland_logo = true
        disable_splash_rendering = true
        ${lib.optionalString (lib.versionAtLeast (lib.getVersion hyprland) "0.53") "disable_watchdog_warning = true"}
      }
      ecosystem {
        no_update_news = true
        no_donation_nag = true
      }
      exec-once = ${start}
      ${cfg.extraHyprland}
    '';

  # If the greeter breaks for any reason, a plain text login takes its place,
  # so you can always get in.
  greeter = pkgs.writeShellScript "halfmoon-greeter" ''
    dir=$(mktemp -d) || dir=${state}
    export HALFMOON_DONE="$dir/done"
    ${lib.optionalString (cfg.cursor != null) ''
      export XCURSOR_THEME="${cfg.cursor.name}" XCURSOR_SIZE="${toString cfg.cursor.size}"
      export XCURSOR_PATH="${cfg.cursor.package}/share/icons:/run/current-system/sw/share/icons"
    ''}
    rm -f "$HALFMOON_DONE"
    ${lib.getExe' hyprland "Hyprland"} --config ${hyprlandConfig} > ${state}/hyprland.log 2>&1 &
    pid=$!
    echo "$pid" > "$HALFMOON_DONE.pid"
    wait "$pid"
    [ -e "$HALFMOON_DONE" ] && exit 0
    exec ${lib.getExe pkgs.tuigreet} --time --remember --sessions ${sessions}/share/wayland-sessions
  '';
in
{
  options.halfmoon.greeter = {
    enable = lib.mkEnableOption "the Halfmoon login screen";
    videos = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/home/you/Videos/Wallpaper";
      description = "Folder of background videos. One is picked at random each time.";
    };
    users = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = lib.attrNames (lib.filterAttrs (_: u: u.isNormalUser) config.users.users);
      defaultText = lib.literalMD "every normal user";
      description = "Who can be chosen on the login screen.";
    };
    keyboard = lib.mkOption {
      type = lib.types.str;
      default = config.services.xserver.xkb.layout;
      defaultText = lib.literalExpression "config.services.xserver.xkb.layout";
      description = "Keyboard layout used to type the password.";
    };
    keyboardVariant = lib.mkOption {
      type = lib.types.str;
      default = config.services.xserver.xkb.variant;
      defaultText = lib.literalExpression "config.services.xserver.xkb.variant";
      description = "Keyboard variant.";
    };
    settings = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      example = { clock24 = true; mainScreen = "DP-1"; };
      description = "The same keys as the shell's config.json.";
    };
    cursor = lib.mkOption {
      type = lib.types.nullOr lib.types.attrs;
      default =
        let
          # The one home-manager already sets for you, if there is one.
          mine = map (name: config.home-manager.users.${name}.home.pointerCursor or null) cfg.users;
          found = builtins.filter (c: c != null && c ? package && c ? name) mine;
        in
        if found == [ ] then null else { inherit (builtins.head found) package name; size = (builtins.head found).size or 24; };
      defaultText = lib.literalMD "home-manager's `home.pointerCursor`, if set";
      example = lib.literalExpression ''{ package = pkgs.bibata-cursors; name = "Bibata-Modern-Classic"; size = 24; }'';
      description = "Mouse cursor on the login screen.";
    };
    extraHyprland = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Extra Hyprland lines, for example your monitor rules.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = !config.services.displayManager.sddm.enable && !config.services.displayManager.gdm.enable;
      message = "Turn off SDDM or GDM to use the Halfmoon greeter.";
    }];

    programs.hyprland.enable = true;
    services.greetd.enable = true;
    services.greetd.settings.default_session = lib.mkForce {
      command = "${greeter}";
      user = "greeter";
    };
    systemd.tmpfiles.rules = [ "d ${state} 0750 greeter greeter -" ];

    # The greeter cannot look inside your home, so only this folder is shown
    # to it, read-only.
    fileSystems = lib.mkIf (cfg.videos != null) {
      ${shown} = {
        device = cfg.videos;
        fsType = "none";
        options = [ "bind" "ro" "nofail" "x-systemd.before=greetd.service" ];
      };
    };

    fonts.packages = [
      (pkgs.google-fonts.override { fonts = [ "Figtree" ]; })
    ];
  };
}
