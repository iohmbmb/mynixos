#!/usr/bin/env bash
# What kitty's own settings say about its font and size: "key value" lines, the
# last one counts. Follows "include", as NixOS and themes use it.
seen=
read_one() {
  local file=$1 dir line key rest
  [ -r "$file" ] || return
  case $seen in *"|$file|"*) return ;; esac
  seen="$seen|$file|"
  dir=$(dirname "$(readlink -f "$file")")
  while IFS= read -r line || [ -n "$line" ]; do
    read -r key rest <<< "$line"
    case $key in
      include)
        rest=${rest//'${HOME}'/$HOME}; rest=${rest//'$HOME'/$HOME}; rest=${rest//'${USER}'/$USER}
        case $rest in "~/"*) rest=$HOME/${rest#??} ;; esac
        case $rest in /*) read_one "$rest" ;; *) read_one "$dir/$rest" ;; esac ;;
      font_family | font_size | initial_window_width | initial_window_height | window_padding_width | window_margin_width)
        printf '%s %s\n' "$key" "$rest" ;;
    esac
  done < "$file"
}
read_one /etc/xdg/kitty/kitty.conf
read_one "${XDG_CONFIG_HOME:-$HOME/.config}/kitty/kitty.conf"
