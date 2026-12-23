#!/usr/bin/env bash
# Runs the rebuild command ($1) in this terminal and keeps a copy of what it says in $2.
rm -f -- "$2.done"
( umask 077; : > "$2" )
set -o pipefail
bash -c "$1" 2>&1 | tee -- "$2"
code=$?
echo "$code" > "$2.done"
printf '\nPress Enter to close'
read -r _
