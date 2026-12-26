#!/usr/bin/env bash
# The file manager's work. It never overwrites. For good, it only deletes
# what you confirmed: from the Trash, or with "destroy".
#   copy|move FOLDER FILE...    rename FILE NAME    folder PARENT NAME
#   trash FILE...    restore NAME...    erase NAME...    empty
#   destroy FILE...    without the Trash
#   extract FILE...    compress FOLDER NAME FILE...    (names in FOLDER)
#   places    free FOLDER    check FOLDER
data=${XDG_DATA_HOME:-$HOME/.local/share}
bin=$data/Trash
failed=0
say() { printf '%s\n' "$1" >&2; failed=1; }
there() { [ -e "$1" ] || [ -L "$1" ]; }

# A name that is still free in a folder: "photo.png", then "photo (2).png".
spare() {
  local folder=$1 name=$2 stem=$2 end='' n=2
  if ! there "$folder/$name"; then printf '%s' "$folder/$name"; return; fi
  if [ "$3" != folder ]; then
    case $name in
      ?*.tar.*) end=.tar.${name##*.tar.}; stem=${name%"$end"} ;;
      ?*.*) end=.${name##*.}; stem=${name%"$end"} ;;
    esac
  fi
  while there "$folder/$stem ($n)$end"; do n=$((n + 1)); done
  printf '%s' "$folder/$stem ($n)$end"
}
good_name() {
  case $1 in
    '' | . | .. | */*) say "\"$1\" cannot be used as a name"; return 1 ;;
  esac
}

action=$1; shift
case $action in
  copy | move)
    into=${1%/}; shift
    [ -d "${into:-/}" ] || { say "That folder no longer exists"; exit 1; }
    for f in "$@"; do
      f=${f%/}
      name=${f##*/}
      there "$f" || { say "$name no longer exists"; continue; }
      kind=file
      if [ -d "$f" ] && [ ! -L "$f" ]; then
        kind=folder
        case "$(realpath -- "${into:-/}")/" in
          "$(realpath -- "$f")"/*) say "$name cannot go inside itself"; continue ;;
        esac
      fi
      if [ "$action" = move ]; then
        [ "$(realpath -- "$(dirname -- "$f")")" = "$(realpath -- "${into:-/}")" ] && continue
        to=$(spare "$into" "$name" $kind; echo x); to=${to%x}
        mv -n -T -- "$f" "$to" || failed=1
      else
        to=$(spare "$into" "$name" $kind; echo x); to=${to%x}
        cp -a --update=none -T -- "$f" "$to" || failed=1
      fi
    done ;;
  rename)
    good_name "$2" || exit 1
    to=$(dirname -- "$1")/$2
    [ "$to" = "$1" ] && exit 0
    there "$to" && { say "\"$2\" already exists here"; exit 1; }
    mv -n -T -- "$1" "$to" || failed=1 ;;
  folder)
    good_name "$2" || exit 1
    there "$1/$2" && { say "\"$2\" already exists here"; exit 1; }
    mkdir -- "$1/$2" || failed=1 ;;
  trash)
    for f in "$@"; do gio trash -- "$f" || failed=1; done ;;
  restore)
    for name in "$@"; do
      good_name "$name" || continue
      path=$(sed -n 's/^Path=//p' "$bin/info/$name.trashinfo" 2>/dev/null | head -n1)
      [ -n "$path" ] || { say "$name: its old place is not known. Cut and paste it instead"; continue; }
      path=${path//\\/\\\\}
      printf -v path '%b' "${path//%/\\x}"
      mkdir -p -- "$(dirname -- "$path")" || { failed=1; continue; }
      kind=file; [ -d "$bin/files/$name" ] && kind=folder
      to=$(spare "$(dirname -- "$path")" "$(basename -- "$path")" $kind; echo x); to=${to%x}
      mv -n -T -- "$bin/files/$name" "$to" && rm -f -- "$bin/info/$name.trashinfo" || failed=1
    done ;;
  erase)
    for name in "$@"; do
      good_name "$name" || continue
      rm -rf -- "$bin/files/$name" && rm -f -- "$bin/info/$name.trashinfo" || failed=1
    done ;;
  destroy)
    home=$(realpath -- "$HOME")
    for f in "$@"; do
      f=${f%/}
      name=${f##*/}
      case $f in /*) ;; *) say "That address is not complete"; continue ;; esac
      good_name "$name" || continue
      there "$f" || { say "$name no longer exists"; continue; }
      folder=$(realpath -- "$(dirname -- "$f")") || { failed=1; continue; }
      # A link is only a link: what it points to stays.
      case "$home/" in "${folder%/}/$name/"*) say "$name holds your whole home, so it stays"; continue ;; esac
      # Never into another disk that happens to be mounted inside.
      rm -rf --one-file-system --preserve-root=all -- "${folder:?}/${name:?}" || failed=1
    done ;;
  empty)
    for part in files info; do
      [ -d "$bin/$part" ] && { find "$bin/$part" -mindepth 1 -delete || failed=1; }
    done ;;
  extract)
    command -v bsdtar > /dev/null || { say "bsdtar is missing. Rebuild first"; exit 1; }
    for f in "$@"; do
      name=${f##*/}
      dir=$(dirname -- "$f")
      stem=$name
      case $name in
        ?*.tar.*) stem=${name%.tar.*} ;;
        ?*.*) stem=${name%.*} ;;
      esac
      work=$(mktemp -d -- "$dir/.halfmoon-XXXXXX") || { say "Nothing can be written in this folder"; continue; }
      # Without -P it never writes outside this folder, whatever the archive says.
      # A session of its own, so it cannot wait for a password nobody sees.
      if said=$(LC_ALL=C.UTF-8 setsid -w bsdtar -xf "$f" -C "$work" < /dev/null 2>&1); then
        shopt -s dotglob nullglob
        inside=("$work"/*)
        shopt -u dotglob nullglob
        if [ ${#inside[@]} -eq 1 ]; then
          # One thing inside needs no folder around it.
          only=${inside[0]}
          kind=file; [ -d "$only" ] && [ ! -L "$only" ] && kind=folder
          to=$(spare "$dir" "${only##*/}" $kind; echo x); to=${to%x}
          mv -n -T -- "$only" "$to" || failed=1
        elif [ ${#inside[@]} -gt 1 ]; then
          chmod 755 -- "$work"
          to=$(spare "$dir" "$stem" folder; echo x); to=${to%x}
          mv -n -T -- "$work" "$to" || failed=1
        else
          say "$name is empty"
        fi
      else
        case $said in
          *assphrase* | *ncrypt*) say "$name is protected by a password" ;;
          *"No space"*) say "There is not enough room for $name" ;;
          *) say "$name could not be opened. It may be damaged" ;;
        esac
      fi
      # What it made itself, wherever it ended.
      [ -d "$work" ] && { chmod -R u+rwX -- "$work"; rm -rf --one-file-system -- "${work:?}"; }
    done ;;
  compress)
    command -v bsdtar > /dev/null || { say "bsdtar is missing. Rebuild first"; exit 1; }
    dir=$1 name=$2; shift 2
    good_name "$name" || exit 1
    case $name in *.zip) ;; *) name=$name.zip ;; esac
    list=()
    for f in "$@"; do
      # "@name" and "-name" mean something else to it.
      case $f in [@-]*) f=./$f ;; esac
      list+=("$f")
    done
    work=$(mktemp -d -- "$dir/.halfmoon-XXXXXX") || { say "Nothing can be written in this folder"; exit 1; }
    if LC_ALL=C.UTF-8 bsdtar --format zip -cf "$work/new.zip" -C "$dir" "${list[@]}" 2> /dev/null; then
      to=$(spare "$dir" "$name"; echo x); to=${to%x}
      mv -n -T -- "$work/new.zip" "$to" || failed=1
    else
      say "The zip could not be made. Something in it may not be readable"
    fi
    rm -rf --one-file-system -- "${work:?}" ;;
  places)
    mkdir -p -m 700 -- "$bin" && mkdir -p -- "$bin/files" "$bin/info"
    conf=${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs
    for pair in DESKTOP:Desktop DOCUMENTS:Documents DOWNLOAD:Downloads PICTURES:Pictures VIDEOS:Videos MUSIC:Music; do
      key=${pair%%:*}
      path=$(sed -n "s/^XDG_${key}_DIR=\"\(.*\)\"/\1/p" "$conf" 2>/dev/null | tail -n1)
      path=${path/#\$HOME/$HOME}
      path=${path:-$HOME/${pair#*:}}
      [ -d "$path" ] && [ "${path%/}" != "$HOME" ] && printf '%s\t%s\n' "$key" "${path%/}"
    done ;;
  free) df -B1 --output=avail -- "$1" 2>/dev/null | tail -n1 | tr -d ' ' ;;
  check) [ -d "$1" ] && [ -r "$1" ] && cd -- "$1" && pwd || say "Cannot open $1" ;;
  *) say "Unknown action" ;;
esac
exit $failed
