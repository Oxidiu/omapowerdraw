#!/bin/bash
# Every 2s prints "<watts> <source> <joules>". Battery discharge = whole system; otherwise CPU package via RAPL.
# The running total lives in $XDG_RUNTIME_DIR (tmpfs): it survives shell restarts and is gone after a reboot.
# Detect the CPU package RAPL counter (Intel and AMD) and the first battery.
R=""
for z in /sys/class/powercap/intel-rapl:[0-9]*; do
  case "$(cat "$z/name" 2>/dev/null)" in package-*) [ -r "$z/energy_uj" ] && { R="$z/energy_uj"; break; } ;; esac
done
B=""
for b in /sys/class/power_supply/*; do
  [ "$(cat "$b/type" 2>/dev/null)" = Battery ] && [ -e "$b/voltage_now" ] && { B="$b"; break; }
done
S="${XDG_RUNTIME_DIR:-/tmp}/oxidiu-powerdraw.joules"
prev=$([ -n "$R" ] && cat "$R" || echo 0); pt=$(date +%s.%N)
while sleep 2; do
  cur=$([ -n "$R" ] && cat "$R" || echo 0); t=$(date +%s.%N)
  st=""; [ -n "$B" ] && st=$(cat "$B/status" 2>/dev/null)
  if [ "$st" = Discharging ]; then
    if [ -r "$B/power_now" ]; then p=$(cat "$B/power_now"); else p=$(awk -v v="$(cat "$B/voltage_now")" -v c="$(cat "$B/current_now")" 'BEGIN{print v*c/1e6}'); fi
    w=$(awk -v p="$p" 'BEGIN{if(p<0)p=-p; printf "%.3f", p/1e6}'); src=battery
  elif [ -z "$R" ]; then
    w=0; src=none
  else
    w=$(awk -v a=$prev -v b=$cur -v t0=$pt -v t1=$t 'BEGIN{d=b-a; if(d<0)d=0; printf "%.3f", d/1e6/(t1-t0)}'); src=rapl
  fi
  total=$(cat "$S" 2>/dev/null); total=${total:-0}
  total=$(awk -v j=$total -v w=$w -v t0=$pt -v t1=$t 'BEGIN{printf "%.1f", j + w*(t1-t0)}')
  echo "$total" > "$S.tmp" && mv "$S.tmp" "$S"
  echo "$w $src $total"
  prev=$cur; pt=$t
done
