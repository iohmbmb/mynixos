#!/bin/sh
# colours.sh NAME TEXT [NAME TEXT...]: writes the shell's colours for other
# programs, and tells those that have to be told.
dir=${XDG_STATE_HOME:-$HOME/.local/state}/halfmoon/colours
mkdir -p "$dir" || exit 1
while [ $# -ge 2 ]; do
  name=$1
  new=$dir/.$name.new
  printf '%s' "$2" > "$new" || exit 1
  shift 2
  if cmp -s "$new" "$dir/$name"; then
    rm -- "$new"
    continue
  fi
  # In one step, so no program ever reads half a file.
  mv -- "$new" "$dir/$name" || exit 1
  case $name in
  kitty.conf)
    # Kitty reads its settings again at this signal. On NixOS it has the second name.
    pkill -USR1 -u "$(id -u)" -x '[.]?kitty(-wrapped)?'
    ;;
  esac
  # Neovim looks at its file by itself.
done
exit 0
