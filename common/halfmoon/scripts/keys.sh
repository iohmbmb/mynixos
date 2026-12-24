#!/bin/sh
# Keys of cloud services, one small file each that only you can open.
#   keys.sh list | read NAME | save NAME (from the input) | forget NAME
umask 077
name=$2
case $name in *[!a-z]*) echo error; exit ;; esac
[ -n "$name" ] || [ "$1" = list ] || { echo error; exit; }
d=${XDG_STATE_HOME:-${HOME:?}/.local/state}/halfmoon/keys
case $1 in
  list) for f in "$d"/*; do [ -s "$f" ] && echo "${f##*/}"; done ;;
  read) head -c 2000 "$d/$name" 2>/dev/null | tr -d ' \t\r\n' ;;
  save)
    mkdir -p "$d" && chmod 700 "$d" || { echo error; exit; }
    # One line. Reading stops there, so the shell need not close its end.
    IFS= read -r key
    [ -n "$key" ] || { echo error; exit; }
    # The new name starts with a dot, so "list" never shows a half-written one.
    if printf '%s' "$key" > "$d/.$name" && mv -f "$d/.$name" "$d/$name"; then echo ok; else echo error; fi ;;
  forget) rm -f -- "${d:?}/${name:?}" && echo ok ;;
esac
exit 0
