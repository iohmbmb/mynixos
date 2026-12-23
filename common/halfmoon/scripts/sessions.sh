#!/bin/sh
# Lists the desktops you can log into: id, name and command, separated by tabs.
# Hyprland always ships a second entry that needs uwsm, so an entry whose
# program is not installed is left out.
list() {
  for f in "$1"/*.desktop; do
    [ -r "$f" ] || continue
    line=$(awk -v id="$(basename "$f" .desktop)" '
      /^\[/ {main = ($0 == "[Desktop Entry]")}
      main && /^Name=/ {name = substr($0, 6)}
      main && /^Exec=/ {cmd = substr($0, 6); gsub(/ %[a-zA-Z]/, "", cmd)}
      main && /^(Hidden|NoDisplay)=true/ {off = 1}
      END {if (cmd != "" && !off) print id "\t" name "\t" cmd}' "$f")
    [ -n "$line" ] || continue
    program=$(printf '%s' "$line" | cut -f3 | cut -d' ' -f1)
    if [ "$2" = all ] || command -v "$program" >/dev/null 2>&1; then
      printf '%s\n' "$line"
    fi
  done
}
found=$(list "$1")
[ -n "$found" ] || found=$(list "$1" all)
[ -n "$found" ] && printf '%s\n' "$found"
exit 0
