# Changes the versions of NixOS. It runs as root, so it only knows these three
# things and takes nothing but numbers. halfmoon.nix installs it, and polkit asks
# for your password first.
#   remove NUMBER...   these go for good
#   keep COUNT         all but the last ones go
#   back NUMBER        use this one again
set -eu
export LC_ALL=C.UTF-8
all=/nix/var/nix/profiles
number() { case ${1:-} in '' | *[!0-9]* | 0*) return 1 ;; esac; [ "${#1}" -le 9 ]; }
stop() { echo "$1" >&2; exit 2; }

what=${1:-}
[ $# -ge 2 ] && [ $# -le 501 ] || stop "Nothing to do."
shift
for n in "$@"; do number "$n" || stop "Not a number."; done
now=$(readlink "$all/system")

tidy() {
  nix-collect-garbage 2>&1 | tail -n 1
  # Takes the removed ones out of the start menu too.
  "$all/system/bin/switch-to-configuration" boot > /dev/null
}
case $what in
remove)
  for n in "$@"; do
    [ -e "$all/system-$n-link" ] || stop "There is no version $n."
    [ "$now" != "system-$n-link" ] || stop "Version $n is in use, so it stays."
  done
  nix-env --profile "$all/system" --delete-generations "$@" > /dev/null
  tidy
  ;;
keep)
  [ $# -eq 1 ] || stop "One number, please."
  nix-env --profile "$all/system" --delete-generations "+$1" > /dev/null
  tidy
  ;;
back)
  [ $# -eq 1 ] && [ -e "$all/system-$1-link" ] || stop "There is no such version."
  nix-env --profile "$all/system" --switch-generation "$1" > /dev/null
  # On its own, so it goes on even when it restarts something the desktop needs.
  systemd-run --collect --no-ask-password --pipe --quiet --service-type=exec --unit=halfmoon-switch \
    "$all/system/bin/switch-to-configuration" switch > /dev/null
  ;;
*) stop "Unknown." ;;
esac
