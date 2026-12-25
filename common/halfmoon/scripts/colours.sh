#!/bin/sh
# colours.sh NAME TEXT: writes the shell's colours for one program, and tells it.
dir=${XDG_STATE_HOME:-$HOME/.local/state}/halfmoon/colours
mkdir -p "$dir" || exit 1
new=$dir/.$1.new
printf '%s' "$2" > "$new" || exit 1
if cmp -s "$new" "$dir/$1"; then
  rm -- "$new"
  exit 0
fi
# In one step, so no program ever reads half a file.
mv -- "$new" "$dir/$1"

case $1 in
kitty.conf)
  # Kitty reads its settings again at this signal. On NixOS it has the second name.
  pkill -USR1 -u "$(id -u)" -x '[.]?kitty(-wrapped)?'
  ;;
esac
exit 0
