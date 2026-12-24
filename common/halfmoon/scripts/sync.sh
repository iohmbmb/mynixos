#!/bin/sh
# Talks to the Syncthing that runs on this computer, whoever started it: this
# shell's NixOS file, your own configuration, Home Manager or you by hand.
#   sync.sh look                 only reads. JSON answers, one per line
#   sync.sh set FOLDER DEVICE... adds or changes the calendar folder, in JSON
# Or one word saying what is wrong: missing, stopped, refused, other USER.
nl='
'
found='' foreign=''
# What a running one was started with tells where its settings are.
for p in "${PROC:-/proc}"/[0-9]*; do
  read -r name 2>/dev/null < "$p/comm" || continue
  case $name in syncthing | .syncthing-wrap*) ;; *) continue ;; esac
  args=$(tr '\0' '\n' < "$p/cmdline" 2>/dev/null)
  vars=$(tr '\0' '\n' 2>/dev/null < "$p/environ" | grep -E '^(STCONFDIR|STHOMEDIR|STGUIADDRESS)=')
  # Both "--home=x" and "--home x" are allowed.
  opt() { printf '%s\n' "$args" | awk -v n="$1" 'hit { print; exit } $0 ~ "^--?" n "=" { sub(/^[^=]*=/, ""); print; exit } $0 ~ "^--?" n "$" { hit = 1 }'; }
  var() { printf '%s\n' "$vars" | sed -n "s/^$1=//p" | head -n 1; }
  dir=$(opt config) gui=$(opt gui-address)
  dir=${dir:-$(opt home)} gui=${gui:-$(var STGUIADDRESS)}
  dir=${dir:-$(var STCONFDIR)}
  dir=${dir:-$(var STHOMEDIR)}
  who=$(stat -c %U "$p" 2>/dev/null)
  [ "$who" = "$(id -un)" ] || foreign=$who
  if [ -n "$dir" ]; then
    found="$found$dir	$gui$nl"
    [ -r "$dir/config.xml" ] || continue
    [ "$who" = "$(id -un)" ] || foreign=
  else
    # Syncthing itself prefers the older place when it is there.
    for dir in "${XDG_CONFIG_HOME:-$HOME/.config}/syncthing" "${XDG_STATE_HOME:-$HOME/.local/state}/syncthing"; do found="$found$dir	$gui$nl"; done
  fi
done
running=${found:+yes}
for dir in "${XDG_STATE_HOME:-$HOME/.local/state}/syncthing" "${XDG_CONFIG_HOME:-$HOME/.config}/syncthing"; do found="$found$dir	$nl"; done

# The key goes in through the input, so other programs cannot see it.
ask() {
  way=$1
  shift
  if [ -n "$sock" ]; then set -- --unix-socket "$sock" "$@"; fi
  printf 'header = "X-API-Key: %s"\n' "$key" | curl -fskL --max-time 5 -K - "$@" "$at/rest/$way" | tr -d '\r\n'
  echo
}
unxml() { sed 's/&lt;/</g; s/&gt;/>/g; s/&#34;/"/g; s/&amp;/\&/g'; }

# The first one that answers wins, but one that has the calendar already wins more.
best=
while IFS='	' read -r dir gui; do
  [ -r "$dir/config.xml" ] || continue
  xml=$(tr '\n' ' ' < "$dir/config.xml" | sed -n 's/.*\(<gui[ >].*<\/gui>\).*/\1/p')
  key=$(printf '%s\n' "$xml" | sed -n 's/.*<apikey>\([^<]*\)<\/apikey>.*/\1/p' | unxml)
  [ -n "$key" ] || continue
  [ -n "$gui" ] || gui=$(printf '%s\n' "$xml" | sed -n 's/.*<address>\([^<]*\)<\/address>.*/\1/p' | unxml)
  sock=
  case $gui in
    unix://*) sock=${gui#unix://} at=http://localhost ;;
    /*) sock=$gui at=http://localhost ;;
    http://* | https://*) at=${gui%/} ;;
    '') at=http://127.0.0.1:8384 ;;
    0.0.0.0:* | :* | '[::]:'*) at=http://127.0.0.1:${gui##*:} ;;
    *) at=http://$gui ;;
  esac
  me=$(ask system/status)
  case $me in *'"myID"'*) ;; *) continue ;; esac
  folders=$(ask config/folders)
  case $folders in *'"halfmoon-calendar"'*) mine=yes ;; *) mine= ;; esac
  if [ -z "$best" ] || [ -n "$mine" ]; then
    best=yes b_me=$me b_folders=$folders b_key=$key b_at=$at b_sock=$sock
    [ -z "$mine" ] || break
  fi
done <<E2
$found
E2
if [ -z "$best" ]; then
  if [ -n "$foreign" ]; then echo "other $foreign"
  elif [ -n "$running" ]; then echo refused
  elif command -v syncthing > /dev/null; then echo stopped
  else echo missing; fi
  exit
fi
key=$b_key at=$b_at sock=$b_sock

if [ "$1" = set ]; then
  folder=$2
  shift 2
  # The computers first: a folder cannot be shared with one that is not known.
  for d in "$@"; do
    ask config/devices -X POST -H 'Content-Type: application/json' -w ' %{http_code}' --data-raw "$d" | grep -q ' 200$' || { echo failed; exit; }
  done
  case $(ask config/folders -X POST -H 'Content-Type: application/json' -w ' %{http_code}' --data-raw "$folder") in *' 200') echo ok ;; *) echo failed ;; esac
  exit
fi
echo "$b_me"
ask system/connections
echo "$b_folders"
ask 'db/status?folder=halfmoon-calendar'
ask config/devices
