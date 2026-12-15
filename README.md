# omarchy-power-widget

Omarchy shell bar widget showing live system power draw (W) and the energy used since boot (kWh).

Plugin id: `oxidiu.powerdraw`

## Install

    omarchy plugin add https://github.com/Oxidiu/omarchy-power-widget.git --enable

Update with `omarchy plugin update oxidiu.powerdraw`, remove with `omarchy plugin remove oxidiu.powerdraw`.

## How it measures

- **On battery (discharging):** the battery's `power_now`, or voltage x current when that is missing. This is the whole system.
- **On AC:** CPU package power from RAPL (`/sys/class/powercap/intel-rapl:*`, Intel and AMD). This is an estimate of the CPU only, not the wall power.
- **Neither available:** shows 0 W and the tooltip says no sensor was found.

The first battery and the first `package-*` RAPL zone found are used. GPU power is not included.

## kWh total

The running total is kept in `$XDG_RUNTIME_DIR` (tmpfs): it survives shell restarts and resets on reboot. Right click the widget to reset it by hand. Time while the shell is stopped is not counted.

## Development

    ./install.sh    # copies the files into ~/.config/omarchy/plugins/oxidiu.powerdraw and validates them

Symlinks are not accepted by the plugin validator, hence the copy.

## License

MIT, see [LICENSE](LICENSE).
