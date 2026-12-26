#!/usr/bin/env bash
# What quick look in Files shows.
#   glance.sh pdf FILE       makes pictures of the first pages, prints their paths
#   glance.sh video FILE     the same with one picture
#   glance.sh text FILE      the first part, or nothing if it is not text
#   glance.sh folder FOLDER  "ITEMS BYTES"
export LC_ALL=C.UTF-8
room() {
  local base=${XDG_RUNTIME_DIR:-/tmp}/halfmoon-glance-$(id -u)
  mkdir -p -m 700 -- "$base" && [ -O "$base" ] || exit 1
  # The pictures of the last one are not needed any more.
  find "$base" -mindepth 1 -delete
  work=$(mktemp -d -- "$base/XXXXXX") || exit 1
}
case $1 in
pdf)
  room
  timeout 20 pdftoppm -l 12 -scale-to 1500 -jpeg -- "$2" "$work/page" 2> /dev/null
  find "$work" -name '*.jpg' | sort
  ;;
video)
  # One picture of a video, or the cover of a song.
  room
  timeout 15 ffmpegthumbnailer -i "$2" -o "$work/one.jpg" -s 1200 -q 9 > /dev/null 2>&1
  [ -s "$work/one.jpg" ] && printf '%s\n' "$work/one.jpg"
  ;;
text)
  [ "$(head -c 4096 -- "$2" | file --brief --mime-encoding -)" = binary ] && exit 0
  head -c 60000 -- "$2" | iconv -c -t UTF-8
  ;;
folder)
  items=$(timeout 5 find "$2" -mindepth 1 -maxdepth 1 -printf x 2> /dev/null | wc -c)
  size=$(timeout 8 du -sxB1 -- "$2" 2> /dev/null | cut -f1)
  printf '%s %s\n' "$items" "${size:-0}"
  ;;
esac
