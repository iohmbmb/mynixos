#!/usr/bin/env bash
# Ends processes and says how it went.
#   stop.sh soft|hard PID:START...    soft lets a program save, hard does not
# START is when it began, so a number that now belongs to another process is
# left alone. Answers: "done", "left PID...", or "denied" when you said no.
export LC_ALL=C
how=$1
shift
[ "$how" = hard ] && signal=KILL || signal=TERM
# Is this still the same one, and not just waiting to be cleared away?
same() {
  local line rest
  { read -r line < "/proc/$1/stat"; } 2>/dev/null || return 1
  rest=${line##*) }
  set -- "$2" $rest
  [ "$2" != Z ] && [ "$2" != X ] && [ "${21}" = "$1" ]
}
mine=() locked=()
for p in "$@"; do
  pid=${p%%:*} start=${p#*:}
  case $pid$start in '' | *[!0-9]*) continue ;; esac
  [ "$pid" -gt 1 ] && same "$pid" "$start" || continue
  if kill -s "$signal" "$pid" 2>/dev/null; then mine+=("$p"); elif same "$pid" "$start"; then locked+=("$p"); fi
done
# Someone else's, such as the system's: that takes your password, once.
if [ ${#locked[@]} -gt 0 ]; then
  if [ "$(id -u)" != 0 ] && command -v pkexec > /dev/null; then
    pkexec "$(command -v bash)" "$(realpath -- "$0")" "$how" "${locked[@]}" > /dev/null 2>&1 || { [ ${#mine[@]} -gt 0 ] || { echo denied; exit 0; }; }
  else
    echo denied
    exit 0
  fi
fi
# A program may need a moment to save and close.
for _ in 1 2 3 4 5 6 7 8 9 10 11 12; do
  left=()
  for p in "${mine[@]}" "${locked[@]}"; do same "${p%%:*}" "${p#*:}" && left+=("${p%%:*}"); done
  [ ${#left[@]} -eq 0 ] && { echo done; exit 0; }
  sleep 0.25
done
echo "left ${left[*]}"
