#!/usr/bin/env bash
# Talks to KDE Connect.
#   phone.sh start | list | refresh
#   phone.sh pair|accept|refuse|unpair|ring|clipboard DEVICE
#   phone.sh send DEVICE FILE...
export LC_ALL=C.UTF-8
base=/modules/kdeconnect
# Its name on the bus changed over the years.
name() { busctl --user list --no-legend 2>/dev/null | awk '{ print $1 }' | grep -xE 'org\.kde\.kdeconnect(\.daemon)?' | sort -r | head -n 1; }
call() { timeout 6 busctl --user --json=short call "$@" 2>/dev/null; }
device() { [[ $1 =~ ^[A-Za-z0-9_-]+$ ]]; }
facts() {
  local all
  all=$(call "$svc" "$1" org.freedesktop.DBus.Properties GetAll s "$2")
  jq -c '.data[0] | map_values(.data)' <<< "${all:-null}" 2>/dev/null || echo '{}'
}

if ! command -v kdeconnect-cli > /dev/null; then
  [ "$1" = list ] && echo '{"installed":false,"on":false,"phones":[]}'
  exit 0
fi
if [ "$1" = start ]; then
  pgrep -u "$(id -u)" -f 'kdeconnectd( |$)' > /dev/null && exit 0
  if command -v kdeconnectd > /dev/null; then
    exec kdeconnectd > /dev/null 2>&1
  fi
  # Or let the bus start it.
  exec kdeconnect-cli --refresh > /dev/null 2>&1
fi
svc=$(name)
if [ -z "$svc" ]; then
  [ "$1" = list ] && echo '{"installed":true,"on":false,"phones":[]}'
  exit 0
fi

case $1 in
list)
  ids=$(call "$svc" "$base" org.kde.kdeconnect.daemon devices bb false false)
  [ -n "$ids" ] || { echo '{"installed":true,"on":false,"phones":[]}'; exit; }
  while IFS= read -r id; do
    device "$id" || continue
    about=$(facts "$base/devices/$id" org.kde.kdeconnect.device)
    battery='{}'
    [ "$(jq -r '(.isPaired and .isReachable) // false' <<< "$about")" = true ] && battery=$(facts "$base/devices/$id/battery" org.kde.kdeconnect.device.battery)
    jq -nc --arg id "$id" --argjson a "${about:-{\}}" --argjson b "${battery:-{\}}" '{ id: $id, name: ($a.name // $id), type: ($a.type // ""),
      near: ($a.isReachable // false), paired: ($a.isPaired // false), asked: ($a.isPairRequested // false), asks: ($a.isPairRequestedByPeer // false),
      code: ($a.verificationKey // ""), charge: ($b.charge // -1), charging: ($b.isCharging // false) }'
  done < <(jq -r '.data[0][]' <<< "$ids") | jq -sc '{ installed: true, on: true, phones: . }'
  ;;
refresh) call "$svc" "$base" org.kde.kdeconnect.daemon forceOnNetworkChange > /dev/null ;;
pair | accept | refuse | unpair)
  device "$2" || exit 1
  declare -A does=([pair]=requestPairing [accept]=acceptPairing [refuse]=cancelPairing [unpair]=unpair)
  call "$svc" "$base/devices/$2" org.kde.kdeconnect.device "${does[$1]}" > /dev/null
  ;;
ring) device "$2" && timeout 8 kdeconnect-cli --device "$2" --ring > /dev/null 2>&1 ;;
clipboard) device "$2" && timeout 8 kdeconnect-cli --device "$2" --send-clipboard > /dev/null 2>&1 ;;
send)
  device "$2" || exit 1
  to=$2
  shift 2
  bad=0
  for file in "$@"; do
    [ -f "$file" ] && timeout 20 kdeconnect-cli --device "$to" --share "$(realpath -- "$file")" > /dev/null 2>&1 || bad=1
  done
  exit $bad
  ;;
esac
