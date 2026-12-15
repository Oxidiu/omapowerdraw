#!/bin/bash
# Every 2s prints "<watts> <source> <joules>". Battery discharge = whole system; otherwise CPU package via RAPL.
# The running total lives in $XDG_RUNTIME_DIR (tmpfs): it survives shell restarts and is gone after a reboot.
R=/sys/class/powercap/intel-rapl:0/energy_uj
B=/sys/class/power_supply/BAT1
S="${XDG_RUNTIME_DIR:-/tmp}/oxidiu-powerdraw.joules"
prev=$(cat $R); pt=$(date +%s.%N)
while sleep 2; do
  cur=$(cat $R); t=$(date +%s.%N)
  st=$(cat $B/status 2>/dev/null)
  if [ "$st" = Discharging ]; then
    v=$(cat $B/voltage_now); c=$(cat $B/current_now)
    w=$(awk -v v=$v -v c=$c 'BEGIN{printf "%.3f", v*c/1e12}'); src=battery
  else
    w=$(awk -v a=$prev -v b=$cur -v t0=$pt -v t1=$t 'BEGIN{d=b-a; if(d<0)d=0; printf "%.3f", d/1e6/(t1-t0)}'); src=rapl
  fi
  total=$(cat "$S" 2>/dev/null); total=${total:-0}
  total=$(awk -v j=$total -v w=$w -v t0=$pt -v t1=$t 'BEGIN{printf "%.1f", j + w*(t1-t0)}')
  echo "$total" > "$S.tmp" && mv "$S.tmp" "$S"
  echo "$w $src $total"
  prev=$cur; pt=$t
done
