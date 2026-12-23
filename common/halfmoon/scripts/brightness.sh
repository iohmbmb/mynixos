#!/bin/sh
# brightness.sh list             -> kind|id|name|current|max, one screen per line
# brightness.sh set kind id value
export LC_ALL=C
case "$1" in
  set)
    if [ "$2" = backlight ]; then exec brightnessctl -q -d "$3" set "$4"
    else exec ddcutil --bus "$3" setvcp 10 "$4"; fi ;;
esac
if command -v brightnessctl >/dev/null 2>&1; then
  brightnessctl -m -l -c backlight 2>/dev/null | head -n1 \
    | awk -F, 'NF>=5{print "backlight|" $1 "|Built-in|" $3 "|" $5}'
fi
if command -v ddcutil >/dev/null 2>&1; then
  ddcutil detect --brief 2>/dev/null | awk '
    /^Display/ {ok=1; bus=""; con=""}
    /^Invalid|^Phantom/ {ok=0}
    ok && /I2C bus:/ {bus=$NF; sub(/.*i2c-/,"",bus)}
    ok && /connector:/ {con=$NF; sub(/^card[0-9]+-/,"",con)}
    ok && /Monitor:/ {if (bus!="") print bus, (con==""?"Screen":con); ok=0}' |
  while read -r bus name; do
    ddcutil --bus "$bus" --brief getvcp 10 2>/dev/null </dev/null \
      | awk -v b="$bus" -v n="$name" '$1=="VCP" && $5>0{print "ddc|" b "|" n "|" $4 "|" $5; exit}'
  done
fi
exit 0
