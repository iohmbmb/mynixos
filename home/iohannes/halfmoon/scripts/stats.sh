#!/bin/sh
# Prints one reading of every sensor, one per line. Each part is optional.
export LC_ALL=C
awk '/^cpu /{t=0; for(i=2;i<=9;i++) t+=$i; print "cpu", t, $5+$6}' /proc/stat
awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{print "mem", t, a}' /proc/meminfo
for h in /sys/class/hwmon/hwmon*; do
  n=$(cat "$h/name" 2>/dev/null)
  case "$n" in
    k10temp|zenpower|coretemp|cpu_thermal)
      [ -r "$h/temp1_input" ] && echo "ctemp $(cat "$h/temp1_input")" && break ;;
  esac
done
if command -v nvidia-smi >/dev/null 2>&1; then
  nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits 2>/dev/null \
    | head -n1 | awk -F', *' 'NF>=4{print "gpu", $1+0, $2+0, $3+0, $4+0}'
else
  # AMD: use the card with the most memory.
  best=0; dir=
  for d in /sys/class/drm/card[0-9]*/device; do
    v=$(cat "$d/mem_info_vram_total" 2>/dev/null) || continue
    if [ "$v" -gt "$best" ]; then best=$v; dir=$d; fi
  done
  if [ -n "$dir" ]; then
    use=$(cat "$dir/gpu_busy_percent" 2>/dev/null || echo 0)
    mem=$(cat "$dir/mem_info_vram_used" 2>/dev/null || echo 0)
    t=$(cat "$dir"/hwmon/hwmon*/temp1_input 2>/dev/null | head -n1)
    echo "gpu $use $((mem / 1048576)) $((best / 1048576)) $((${t:-0} / 1000))"
  fi
fi
i=$(awk '$2=="00000000"{print $1; exit}' /proc/net/route)
if [ -n "$i" ]; then
  awk -v i="$i:" '{sub(/^ +/,"")} index($0,i)==1{sub(/^[^:]*:/,""); print "net", $1, $9}' /proc/net/dev
  a=$(ip -4 -o addr show dev "$i" 2>/dev/null | awk '{split($4,p,"/"); print p[1]; exit}')
  [ -n "$a" ] && echo "ip $a"
fi
g=$(readlink /nix/var/nix/profiles/system 2>/dev/null)
if [ -n "$g" ]; then
  s=$(stat -c %Y "/nix/var/nix/profiles/$g" 2>/dev/null)
  g=${g#system-}; echo "nixos ${g%-link} ${s:-0}"
fi
exit 0
