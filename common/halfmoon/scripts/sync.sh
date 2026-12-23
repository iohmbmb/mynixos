#!/bin/sh
# Asks the Syncthing on this computer how the calendar folder is doing. It only
# reads. Three answers in JSON, one per line, or one word saying what is wrong.
d=$HOME/.config/syncthing
command -v syncthing > /dev/null || { echo missing; exit; }
key=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$d/config.xml" 2>/dev/null | head -n 1)
[ -n "$key" ] || { echo stopped; exit; }
at=$(sed -n '/<gui /,/<\/gui>/s/.*<address>\(.*\)<\/address>.*/\1/p' "$d/config.xml" | head -n 1)
# The key goes in through the input, so other programs cannot see it.
ask() { printf 'header = "X-API-Key: %s"\n' "$key" | curl -skL --max-time 5 -K - "http://${at:-127.0.0.1:8384}/rest/$1" | tr -d '\n'; echo; }
me=$(ask system/status)
[ -n "$me" ] || { echo stopped; exit; }
echo "$me"
ask system/connections
ask config/folders
ask db/status?folder=halfmoon-calendar
