#!/usr/bin/env bash
# Runs the rebuild command ($1) in this terminal and keeps a copy of what it says in $2.
rm -f -- "$2.done"
( umask 077; : > "$2" )
set -o pipefail
# Closing the terminal counts as an answer too.
trap 'echo 1 > "$2.done"' EXIT
bash -c "$1" 2>&1 | tee -i -- "$2"
code=$?
echo "$code" > "$2.done"
trap - EXIT
printf '\nPress Enter to close'
read -r _
