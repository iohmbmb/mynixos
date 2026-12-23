#!/bin/sh
# Runs each time something is copied, with the copy on its input. Passwords are
# never saved: neither what a password manager marks as secret, nor anything
# copied while one of the apps named here is in front.
hidden() { cat > /dev/null; echo private; exit 0; }
case ${CLIPBOARD_STATE:-data} in
  data) ;;
  sensitive) hidden ;;
  *) cat > /dev/null; exit 0 ;;   # the clipboard was emptied
esac
wl-paste --list-types 2>/dev/null | grep -qi 'passwordManagerHint' && hidden
front=$(hyprctl activewindow -j 2>/dev/null | sed -n 's/^ *"class": "\(.*\)",*$/\1/p' | head -n 1 | tr '[:upper:]' '[:lower:]')
for app in "$@"; do
  case $front in *"$app"*) [ -n "$app" ] && hidden ;; esac
done
cliphist store
echo data
