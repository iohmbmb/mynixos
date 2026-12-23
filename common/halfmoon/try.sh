#!/bin/sh
# Tries the shell without installing anything.
#   sh try.sh         in a window: a small Hyprland inside your real one
#   sh try.sh here    on your real desktop, until Ctrl+C
#   sh try.sh greeter [folder of videos]    the login screen, in a window
dir=$(cd "$(dirname "$0")" && pwd) || exit 1

if [ -z "$HALFMOON_TRY" ]; then
  # First run: fetch the tools into the Nix store, then start again with them.
  HALFMOON_TRY=1
  export HALFMOON_TRY
  exec nix-shell "$dir/try.nix" --run "sh '$dir/try.sh' '${1:-window}' '$2'"
fi

# Settings and clipboard history of the test go here and are deleted after.
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM
export XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache"
mkdir -p "$XDG_STATE_HOME" "$XDG_CACHE_HOME"
qs --version

if [ "$1" = here ]; then
  qs -p "$dir"
  exit
fi

log=/tmp/halfmoon-try.log
cat > "$tmp/start.sh" <<S
exec qs -p "$dir" > "$log" 2>&1
S

if [ "$1" = greeter ]; then
  videos=$2
  if [ -z "$videos" ]; then
    for d in "$HOME"/Videos/[Ww]all*; do [ -d "$d" ] && videos=$d && break; done
  fi
  if [ -n "$videos" ]; then echo "Videos from: $videos"
  else echo "No video folder found. Give it like this: sh try.sh greeter ~/Videos/Folder"; fi
  HALFMOON_GREETER="{\"preview\":true,\"users\":[{\"name\":\"$USER\",\"title\":\"$USER\"}],\"videos\":\"$videos\"}"
  export HALFMOON_GREETER
  cat > "$tmp/start.sh" <<S
exec qs -p "$dir/greeter.qml" > "$log" 2>&1
S
  echo "Do not type your real password: here any word works, and 'no' shows the error."
fi

# Hyprland changed its settings language in 0.55.
minor=$(Hyprland --version 2>/dev/null | sed -n 's/^Hyprland v\{0,1\}0\.\([0-9]*\).*/\1/p' | head -n1)
if [ "${minor:-55}" -ge 55 ]; then
  conf="$tmp/hyprland.lua"
  cat > "$conf" <<C
hl.config({ misc = { disable_hyprland_logo = true } })
hl.on("hyprland.start", function() hl.exec_cmd("sh $tmp/start.sh") end)
hl.bind("ALT + SPACE", hl.dsp.exec_cmd("qs ipc -p '$dir' call shell toggle launcher"))
hl.bind("ALT + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind("ALT + M", hl.dsp.exit())
hl.window_rule({ match = { title = "^Halfmoon (Calendar|Monitor|Mixer|Network|Files)$" }, float = true })
pcall(function() hl.config({ misc = { disable_watchdog_warning = true } }) end)
C
else
  conf="$tmp/hyprland.conf"
  cat > "$conf" <<C
misc {
  disable_hyprland_logo = true
}
exec-once = sh $tmp/start.sh
bind = ALT, SPACE, exec, qs ipc -p '$dir' call shell toggle launcher
bind = ALT, RETURN, exec, kitty
bind = ALT, M, exit
windowrulev2 = float, title:^Halfmoon (Calendar|Monitor|Mixer|Network|Files)$
C
fi

# Without these, the inner Hyprland would tell the rest of your real session
# to open its windows inside the test.
export HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_SD_NOTIFY=1
echo "Alt+Space launcher, Alt+Enter terminal, Alt+M to quit the test."
Hyprland --config "$conf" > /tmp/halfmoon-hyprland.log 2>&1
echo "Messages from the shell (all of them are in $log):"
grep -iE 'warn|error' "$log" | head -n 40
exit 0
