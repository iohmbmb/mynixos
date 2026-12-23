#!/usr/bin/env bash
# Writes one text file for the assistant, and nothing else.
#   check FOLDER                           may this folder be chosen at all?
#   write ROOT FILE HOW LENGTH [KEPT-OUT...]   the content comes on the input
# The writing happens in a sandbox (bubblewrap) where only ROOT exists. The rest
# of the disk is not there, so no trick with links or names can reach it.
# Without the sandbox it refuses. First line of the output: ok or error.
export LC_ALL=C
no() { printf 'error\n%s\n' "$1"; exit 0; }
home=$(realpath -e -- "$HOME") || no "Your home folder was not found"

check() {
  local dir=$1 part x
  [ -d "$dir" ] || no "This folder does not exist"
  [ "$(realpath -e -- "$dir")" = "$dir" ] || no "This folder is a link, or was replaced by one"
  case $dir in *[[:cntrl:]]*) no "This folder has a strange name" ;; esac
  case $dir in
    "$home"/?*) part=${dir#"$home"} ;;
    /mnt/?* | /media/?* | /run/media/?*/?*) part=$dir ;;
    "$home") no "Your whole home folder is too much. Choose a folder in it" ;;
    *) no "Only folders in your home or on another drive can be chosen" ;;
  esac
  case $part in */.*) no "Hidden folders hold settings and keys, so they cannot be chosen" ;; esac
  for x in "${XDG_CONFIG_HOME:-}" "${XDG_STATE_HOME:-}" "${XDG_DATA_HOME:-}" "${XDG_CACHE_HOME:-}"; do
    x=$(realpath -m -- "${x:-$home/.config}")
    case $dir/ in "$x"/*) no "This folder holds the settings of your apps" ;; esac
    case $x/ in "$dir"/*) no "This folder holds the settings of your apps" ;; esac
  done
  { [ -e "$dir/etc/passwd" ] || [ -e "$dir/nix/store" ]; } && no "This is a whole system, not a folder of yours"
  [ -w "$dir" ] || no "You cannot write in this folder yourself"
}

# Runs inside the sandbox. ROOT is /w there.
inside='
no() { printf "error\n%s\n" "$1"; exit 0; }
rest=$1 how=$2 length=$3
cd /w || no "The folder could not be opened"
at=.
while [ "${rest#*/}" != "$rest" ]; do
  part=${rest%%/*} rest=${rest#*/}
  [ -L "$at/$part" ] && no "$part is a link to somewhere else"
  if [ ! -d "$at/$part" ]; then
    [ -e "$at/$part" ] && no "$part is a file, not a folder"
    mkdir -- "$at/$part" 2>/dev/null || no "The folder $part could not be made"
  fi
  at=$at/$part
done
to=$at/$rest
[ -L "$to" ] && no "This file is a link to somewhere else"
if [ "$how" = new ]; then
  [ -e "$to" ] && no "This file already exists"
else
  [ -f "$to" ] || no "This file does not exist yet"
  [ "$(stat -c %s -- "$to")" -le 5000000 ] || no "This file is too big to change"
  [ ! -s "$to" ] || grep -qI "" -- "$to" || no "This is not a text file"
fi
tmp=$(mktemp "$at/.halfmoon-XXXXXXXX" 2>/dev/null) || no "Writing here is not allowed"
trap "rm -f -- \"\$tmp\"" EXIT
mode=$(printf %o $((0666 & ~$(umask))))
if [ "$how" != new ]; then mode=$(stat -c %a -- "$to"); fi
if [ "$how" = add ]; then
  cat -- "$to" > "$tmp" || no "The file could not be read"
  [ ! -s "$to" ] || [ -z "$(tail -c 1 -- "$to")" ] || echo >> "$tmp"
fi
before=$(stat -c %s -- "$tmp")
head -c "$length" >> "$tmp"
[ "$(stat -c %s -- "$tmp")" = $((before + length)) ] || no "Only a part could be written, so nothing was changed"
chmod "$mode" -- "$tmp" && chmod a-xst -- "$tmp" || no "The file could not be finished"
sync -- "$tmp"
kept=
if [ "$how" = replace ]; then
  stem=$rest end=
  case $rest in ?*.*) end=.${rest##*.} stem=${rest%.*} ;; esac
  kept="$stem (old)$end" n=2
  while [ -e "$at/$kept" ] || [ -L "$at/$kept" ]; do kept="$stem (old $n)$end"; n=$((n + 1)); done
  cp -p --no-dereference -- "$to" "$at/$kept" || no "The old version could not be kept, so nothing was changed"
fi
if [ "$how" = new ]; then
  mv -nT -- "$tmp" "$to"
  [ -e "$tmp" ] && no "This file already exists"
else
  mv -fT -- "$tmp" "$to" || no "The file could not be saved"
fi
printf "ok\n%s\n" "$kept"
'

case $1 in
  check)
    dir=$(realpath -e -- "$2") || no "This folder does not exist"
    check "$dir"
    printf 'ok\n%s\n' "$dir" ;;
  write)
    root=$2 rest=$3 how=$4 length=$5
    shift 5
    check "$root"
    case $how in new | add | replace) ;; *) no "It can only create, add or replace" ;; esac
    case $length in '' | *[!0-9]* | ???????*) no "The text is too long" ;; esac
    # The same rules as in lib/logic.js, checked again here.
    case /$rest/ in *//* | */.* | *[[:cntrl:]]*) no "This name is not allowed" ;; esac
    case $rest in *.[Dd][Ee][Ss][Kk][Tt][Oo][Pp]) no "This kind of file is not allowed" ;; esac
    command -v bwrap > /dev/null || no "The sandbox (bubblewrap) is not installed, so nothing is written"
    locks=()
    for out in "$@"; do
      out=${out%/}
      case $root/ in "$out"/*) no "You keep it out of this folder" ;; esac
      case $root/$rest/ in "$out"/*) no "You keep it out of this folder" ;; esac
      case $out in
        "$root"/*)
          [ -e "$out" ] || continue
          [ "$(realpath -e -- "$out")" = "$out" ] || no "A folder you keep it out of was replaced by a link"
          locks+=(--ro-bind "$out" "/w/${out#"$root"/}") ;;
      esac
    done
    tools=
    for t in bash mv grep; do
      d=$(readlink -f -- "$(command -v "$t")"); d=${d%/*}
      case :$tools: in *":$d:"*) ;; *) tools=$tools${tools:+:}$d ;; esac
    done
    out=$(bwrap --unshare-all --die-with-parent --new-session --cap-drop ALL --clearenv --setenv PATH "$tools" --setenv LC_ALL C \
      --ro-bind-try /nix/store /nix/store --ro-bind-try /usr /usr --ro-bind-try /lib /lib --ro-bind-try /lib64 /lib64 --ro-bind-try /bin /bin \
      --dev /dev --bind "$root" /w "${locks[@]}" --chdir /w \
      "$(readlink -f -- "$(command -v bash)")" --norc --noprofile -c "$inside" _ "$rest" "$how" "$length" 2>/dev/null)
    case $out in ok* | error*) printf '%s\n' "$out" ;; *) no "The sandbox could not start, so nothing is written" ;; esac ;;
esac
