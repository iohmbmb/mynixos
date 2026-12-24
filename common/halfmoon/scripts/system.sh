#!/usr/bin/env bash
# The versions of this NixOS computer and its updates.
#   system.sh info FOLDER             what is installed, as JSON
#   system.sh check FOLDER            what is newer, without changing anything
#   system.sh diff OLD NEW            what changed between two versions
# These run in a terminal, where sudo asks for your password:
#   system.sh update FOLDER COMMAND   newer inputs, then the rebuild command
#   system.sh back NUMBER             use an older version again
#   system.sh clean KEEP              remove all but the last versions
#   system.sh remove NUMBER...        remove these versions
export LC_ALL=C.UTF-8
root=${HALFMOON_ROOT:-}
all=$root/nix/var/nix/profiles
nix=(nix --extra-experimental-features 'nix-command flakes')

# Where the configuration is: the folder given, or the usual places.
place() {
  local d
  for d in "$1" "$HOME/.config/nixos" "$HOME/nixos" "$HOME/.nixos" "$HOME/dotfiles" "$root/etc/nixos"; do
    if [ -n "$d" ] && [ -f "$d/flake.nix" ]; then
      (cd -- "$d" && pwd -P)
      return
    fi
  done
}
# The inputs named in flake.nix itself, with their dates.
inputs() {
  jq -c '. as $l | [ ($l.nodes[$l.root].inputs // {}) | to_entries[] | select(.value | type == "string")
    | .key as $k | $l.nodes[.value].locked | select(. != null and .type != "path")
    | { name: $k, id: ((.rev // .narHash // "") | tostring), date: (.lastModified // 0) } ]' "$1" 2>/dev/null || echo '[]'
}
kernel() { basename "$(dirname "$(readlink -f "$1/kernel" 2>/dev/null)")" 2>/dev/null | sed -n 's/^[a-z0-9]\{32\}-linux-//p'; }
number() { [[ $1 =~ ^[0-9]+$ ]]; }

case $1 in
info)
  dir=$(place "$2")
  now=$(basename "$(readlink "$all/system" 2>/dev/null)" | sed -n 's/^system-\([0-9]*\)-link$/\1/p')
  versions=$(for link in "$all"/system-*-link; do
    [ -e "$link" ] || continue
    n=${link##*/system-}
    printf '%s\t%s\t%s\t%s\n' "${n%-link}" "$(stat -c %Y "$link")" "$(cat "$link/nixos-version" 2>/dev/null)" "$(kernel "$link")"
  done | sort -rn | jq -Rsc 'split("\n") | map(select(. != "") | split("\t") | { number: (.[0] | tonumber), date: (.[1] | tonumber), name: .[2], kernel: .[3] })')
  # A new kernel only runs after a restart.
  restart=false
  for part in kernel kernel-modules initrd; do
    a=$(readlink -f "$root/run/booted-system/$part" 2>/dev/null) b=$(readlink -f "$root/run/current-system/$part" 2>/dev/null)
    [ -n "$a" ] && [ -n "$b" ] && [ "$a" != "$b" ] && restart=true
  done
  read -r size free < <(df -B1 --output=size,avail "$root/nix" 2>/dev/null | tail -n 1)
  jq -nc --arg dir "$dir" --argjson now "${now:-0}" --argjson versions "${versions:-[]}" --argjson restart "$restart" \
    --argjson size "${size:-0}" --argjson free "${free:-0}" --argjson inputs "$([ -n "$dir" ] && inputs "$dir/flake.lock" || echo '[]')" \
    --argjson modules "$([ -n "$dir" ] && [ -f "$dir/.gitmodules" ] && echo true || echo false)" \
    '{ folder: $dir, now: $now, versions: $versions, restart: $restart, size: $size, free: $free, inputs: $inputs, submodules: $modules }'
  ;;
check)
  dir=$(place "$2")
  [ -n "$dir" ] || { echo '{"error":"no flake.nix was found"}'; exit; }
  work=$(mktemp -d)
  trap 'rm -r -- "${work:?}"' EXIT
  if said=$("${nix[@]}" flake update --flake "$dir" --output-lock-file "$work/new.lock" 2>&1); then
    # Nothing is written when nothing is newer.
    [ -f "$work/new.lock" ] || cp -- "$dir/flake.lock" "$work/new.lock"
    jq -nc --argjson old "$(inputs "$dir/flake.lock")" --argjson new "$(inputs "$work/new.lock")" '
      ($old | map({ (.name): . }) | add // {}) as $was
      | { newer: [ $new[] | select($was[.name].id != .id) | { name, from: ($was[.name].date // 0), to: .date } ] }'
  else
    jq -nc --arg e "$(printf '%s' "$said" | grep -i 'error' | tail -n 1 | cut -c1-300)" '{ error: (if $e == "" then "the search for updates failed" else $e end) }'
  fi
  ;;
diff)
  number "$2" && number "$3" || exit 1
  NO_COLOR=1 "${nix[@]}" store diff-closures "$all/system-$2-link" "$all/system-$3-link" 2>/dev/null | sed "s/$(printf '\033')\[[0-9;]*m//g"
  ;;
update)
  dir=$(place "$2")
  [ -n "$dir" ] || { echo "No flake.nix was found."; exit 1; }
  old=$(mktemp)
  trap 'rm -- "$old"' EXIT
  [ -f "$dir/flake.lock" ] && cp -- "$dir/flake.lock" "$old"
  # After Ctrl+C it still tidies up below.
  trap : INT
  echo "Looking for newer versions..."
  if "${nix[@]}" flake update --flake "$dir" && { echo; bash -c "$3"; }; then
    exit 0
  fi
  # Your configuration goes back to what worked.
  if [ -s "$old" ]; then
    cat -- "$old" > "$dir/flake.lock"
    echo
    echo "The update did not work. Your flake.lock is back as it was, and the computer keeps its current version."
  fi
  exit 1
  ;;
back)
  number "$2" && [ -e "$all/system-$2-link" ] || { echo "There is no version $2."; exit 1; }
  echo "Going back to version $2..."
  sudo nix-env --profile "$all/system" --switch-generation "$2" && sudo "$all/system/bin/switch-to-configuration" switch
  ;;
remove)
  shift
  now=$(readlink "$all/system")
  [ $# -gt 0 ] || exit 1
  for n in "$@"; do
    number "$n" && [ -e "$all/system-$n-link" ] || { echo "There is no version $n."; exit 1; }
    [ "$now" != "system-$n-link" ] || { echo "Version $n is in use, so it stays."; exit 1; }
  done
  echo "Removing: $*"
  sudo nix-env --profile "$all/system" --delete-generations "$@" && sudo nix-collect-garbage \
    && sudo "$all/system/bin/switch-to-configuration" boot
  ;;
clean)
  number "$2" && [ "$2" -ge 1 ] || exit 1
  echo "Keeping the last $2 versions..."
  # The last line takes the removed ones out of the start menu too.
  sudo nix-env --profile "$all/system" --delete-generations "+$2" && sudo nix-collect-garbage \
    && sudo "$all/system/bin/switch-to-configuration" boot
  ;;
esac
