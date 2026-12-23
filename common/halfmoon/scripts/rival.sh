#!/bin/sh
# Which program receives the notifications: "find" prints its number and name,
# "stop NUMBER" ends it, if it is still the one.
owner() {
  gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
    --method org.freedesktop.DBus.GetConnectionUnixProcessID org.freedesktop.Notifications 2>/dev/null |
    sed -n 's/^(uint32 \([0-9]*\),)$/\1/p'
}
id=$(owner)
[ -n "$id" ] || exit 0
# NixOS starts some programs under a name like ".dunst-wrapped".
name=$(sed 's/^\.//; s/-wrap.*$//' "/proc/$id/comm" 2>/dev/null)
case $1 in
  find) echo "$id $name" ;;
  stop)
    [ "$id" = "$2" ] || exit 0
    systemctl --user stop "$name.service" 2>/dev/null
    kill "$id" 2>/dev/null
    exit 0 ;;
esac
