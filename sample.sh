#!/bin/bash
# Prints "<watts> <source>" every 2s. Battery discharge = whole system; otherwise CPU package via RAPL.
R=/sys/class/powercap/intel-rapl:0/energy_uj
B=/sys/class/power_supply/BAT1
prev=$(cat $R); pt=$(date +%s.%N)
while sleep 2; do
  cur=$(cat $R); t=$(date +%s.%N)
  st=$(cat $B/status 2>/dev/null)
  if [ "$st" = Discharging ]; then
    v=$(cat $B/voltage_now); c=$(cat $B/current_now)
    awk -v v=$v -v c=$c 'BEGIN{printf "%.1f battery\n", v*c/1e12}'
  else
    awk -v a=$prev -v b=$cur -v t0=$pt -v t1=$t 'BEGIN{d=b-a; if(d<0)d=0; printf "%.1f rapl\n", d/1e6/(t1-t0)}'
  fi
  prev=$cur; pt=$t
done
