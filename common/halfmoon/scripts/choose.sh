#!/usr/bin/env bash
# "Choose a file" and "Save as" of other apps, in the shell's Files window.
#   choose.sh MULTIPLE DIRECTORY SAVE PATH OUT [DEBUG]   how xdg-desktop-portal-termfilechooser
#                                                        calls it; the answer goes in OUT
#   choose.sh answer ID [PATH...]                        how the shell answers
#   choose.sh open ADDRESS                               opens a folder in Files
base=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/halfmoon-choose
shell() {
  # The second way is for when this runs without knowing the screen.
  timeout 5 qs ipc -c halfmoon call choose "$@" 2> /dev/null || timeout 5 qs ipc --any-display -c halfmoon call choose "$@" 2> /dev/null
}

case $1 in
answer)
  id=$2
  [[ $id =~ ^[A-Za-z0-9]+$ ]] && [ -d "$base/$id" ] || exit 1
  shift 2
  for path in "$@"; do printf '%s\n' "$path"; done > "$base/$id/new"
  mv -- "$base/$id/new" "$base/$id/done"
  exit
  ;;
open)
  [ "$(shell folder "$2")" = ok ]
  exit
  ;;
esac

multiple=$1 directory=$2 save=$3 path=$4 out=$5
[ -n "$out" ] || exit 1
mkdir -p -m 700 "$base" || exit 1
room=$(mktemp -d "$base/XXXXXXXX") || exit 1
trap 'rm -r -- "${room:?}"' EXIT
id=${room##*/}

if [ "$(shell ask "$id" "$multiple" "$directory" "$save" "$path")" = ok ]; then
  turn=0
  until [ -f "$room/done" ]; do
    sleep 0.15
    turn=$((turn + 1))
    # The shell may have been restarted in the meantime.
    [ $((turn % 20)) -ne 0 ] || [ "$(shell alive "$id")" = yes ] || [ -f "$room/done" ] || exit 1
  done
  cat -- "$room/done" > "$out"
  exit 0
fi

# Without the shell, a plain window, so you can always save your work.
command -v zenity > /dev/null || exit 1
export GTK_USE_PORTAL=0
args=(--file-selection --separator=$'\n')
[ -z "$path" ] || args+=("--filename=$path")
[ "$multiple" != 1 ] || args+=(--multiple)
[ "$directory" != 1 ] || args+=(--directory)
[ "$save" != 1 ] || args+=(--save)
zenity "${args[@]}" > "$out"
