#!/usr/bin/env bash
# Finds packages and options in this computer's own NixOS version. It only reads.
#   nixos.sh both|package|option WORD...
# The options come from halfmoon.nix. The packages come from "nix search", kept
# until the next update, because reading them all takes a while.
export LC_ALL=C.UTF-8
kind=$1
shift
options=${HALFMOON_OPTIONS:-/etc/halfmoon/options.json}
keep=${XDG_CACHE_HOME:-$HOME/.cache}/halfmoon
version=$(cat /run/current-system/nixos-version 2>/dev/null || echo unknown)
list=$keep/packages-${version//[^A-Za-z0-9.-]/_}.json
missing=()
words=$(printf '%s\n' "$@" | jq -Rsc 'split("\n") | map(select(. != ""))')
found_options='[]' found_packages='[]'

# A name that fits counts more than a description, and a short name more than a long one.
if [ "$kind" != package ]; then
  if [ -r "$options" ]; then
    found_options=$(jq -c --argjson w "$words" '
      def text: if type == "object" then (.text // "") else (. // "" | tostring) end;
      [ to_entries[] | .key as $k | ($k | ascii_downcase) as $n | (.value.description | text) as $d | ($d | ascii_downcase) as $l
        | select(all($w[]; . as $x | ($n | contains($x)) or ($l | contains($x))))
        | { name: $k, type: (.value.type // ""), "default": (.value.default | text), example: (.value.example | text), about: $d,
            rank: (([$w[] as $x | if ($n | split(".") | any(. == $x)) then 60 elif ($n | contains($x)) then 25 else 0 end] | add)
              + (if ($n | endswith(".enable")) then 30 else 0 end) + (if ($n | test("^(programs|services|hardware)\\.")) then 8 else 0 end) - ($n | length) / 4) } ]
      | sort_by(-.rank) | .[:6] | map(del(.rank))' "$options" 2>/dev/null) || missing+=(options)
  else
    missing+=(options)
  fi
fi
if [ "$kind" != option ]; then
  if [ ! -s "$list" ] && command -v nix > /dev/null; then
    mkdir -p "$keep"
    new=$(mktemp "$keep/.new.XXXXXX")
    if nice -n 15 nix --extra-experimental-features 'nix-command flakes' search nixpkgs '^' --json 2>/dev/null \
      | jq -c '[ to_entries[] | { name: (.key | sub("^legacyPackages\\.[^.]+\\."; "")), version: (.value.version // ""), about: (.value.description // "") } ]' > "$new" 2>/dev/null \
      && [ "$(head -c 3 "$new")" = '[{"' ]; then
      # Lists of older versions are not needed any more.
      find "$keep" -maxdepth 1 -name 'packages-*.json' -delete
      mv -f "$new" "$list"
    fi
    find "$keep" -maxdepth 1 -name '.new.*' -delete
  fi
  if [ -s "$list" ]; then
    found_packages=$(jq -c --argjson w "$words" '
      [ .[] | (.name | ascii_downcase) as $n | (.about | ascii_downcase) as $l
        | select(all($w[]; . as $x | ($n | contains($x)) or ($l | contains($x))))
        | . + { rank: (([$w[] as $x | if $n == $x then 100 elif ($n | startswith($x)) then 40 elif ($n | contains($x)) then 20 else 0 end] | add)
              - ($n | length) / 3 - (if ($n | contains(".")) then 25 else 0 end)) } ]
      | sort_by(-.rank) | .[:6] | map(del(.rank))' "$list" 2>/dev/null) || missing+=(packages)
  else
    missing+=(packages)
  fi
fi
jq -nc --argjson o "${found_options:-[]}" --argjson p "${found_packages:-[]}" --args '{ options: $o, packages: $p, missing: $ARGS.positional }' "${missing[@]}"
