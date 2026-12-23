#!/bin/sh
# Lists the desktops you can log into: id, name and command, separated by tabs.
for f in "$1"/*.desktop; do
  [ -r "$f" ] || continue
  awk -v id="$(basename "$f" .desktop)" '
    /^\[/ {main = ($0 == "[Desktop Entry]")}
    main && /^Name=/ {name = substr($0, 6)}
    main && /^Exec=/ {cmd = substr($0, 6); gsub(/ %[a-zA-Z]/, "", cmd)}
    main && /^(Hidden|NoDisplay)=true/ {off = 1}
    END {if (cmd != "" && !off) print id "\t" name "\t" cmd}' "$f"
done
exit 0
