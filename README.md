# powerdraw

Omarchy shell bar widget showing power draw in W and energy used since boot in kWh.

- On battery discharge: voltage x current of BAT1 (whole system).
- On AC: CPU package power from Intel RAPL (`/sys/class/powercap/intel-rapl:0`), an estimate.
- The kWh total is kept in `$XDG_RUNTIME_DIR` (tmpfs): it survives shell restarts and resets on reboot.
- Right click resets the kWh counter.

## Install

Copy it into the plugins dir (symlinks are not allowed) and add it to the bar:

    ./install.sh
    omarchy bar put oxidiu.powerdraw --after crmne.omastats
