# omapowerdraw

Omarchy shell bar widget showing live system power draw (W), the energy used today (kWh) and the total for the current month. Click it for a popup with a month/year histogram.

Plugin id: `oxidiu.omapowerdraw`

![The widget in the bar](docs/bar-widget.png)

| Months | Years |
| --- | --- |
| ![Popup with the monthly histogram](docs/popup-months.png) | ![Popup with the yearly histogram](docs/popup-years.png) |

*Histogram values in the screenshots are sample data.*

## Install

    omarchy plugin add https://github.com/Oxidiu/omapowerdraw.git --enable

Choose where it goes on the bar when asked (it suits the section next to the clock). Afterwards:

    omarchy plugin update oxidiu.omapowerdraw    # pull the latest version, then: omarchy restart shell
    omarchy plugin remove oxidiu.omapowerdraw

Omarchy does not update git plugins on its own; `omarchy update` only reloads them.

**Requirements:** `python3`, and a battery or a readable RAPL counter (see below). Nothing is sent over the network.

## How it measures

- **On battery (discharging):** the battery's `power_now`, or voltage x current when that is missing. This is the whole system.
- **On AC:** CPU package power from RAPL (`/sys/class/powercap/intel-rapl:*`, Intel and AMD). This is an estimate of the CPU only, not the wall power.
- **Neither available:** shows 0 W and the tooltip says no sensor was found.

The first battery and the first `package-*` RAPL zone found are used. GPU power is not included.

On some systems `/sys/class/powercap/intel-rapl:0/energy_uj` is readable by root only. If the widget shows 0 W on AC, check `cat /sys/class/powercap/intel-rapl:0/energy_uj`; the plugin never asks for root.

## Popup

Left click the widget:

- **Show in bar:** toggle buttons (outlined in the theme accent when on) for power now, per day (today) and this month. Saved as `show` in `~/.config/omarchy/shell.json`.
- **Totals:** today and this calendar month.
- **Histogram:** kWh per month for the last 12 months, or per year (`chart` setting). Hover a bar for its value next to the cursor.

## kWh totals

Today's, the month's and the yearly totals come from daily totals persisted in `~/.local/state/oxidiu-powerdraw/daily.json` (flushed every 30 s and on exit). The day total restarts at midnight and survives shell restarts and reboots. Delete that file to start the history over. Time while the shell is stopped, and suspend gaps, are not counted.

## Settings

Both are saved by the popup in the widget's entry in `~/.config/omarchy/shell.json`, and can be edited by hand:

```json
{ "id": "oxidiu.omapowerdraw", "show": "watts,day,month", "chart": "months" }
```

- `show`: comma-separated, any of `watts`, `day`, `month` (empty shows only the icon).
- `chart`: `months` or `years`.

## Languages

English, Romanian, Chinese (Simplified), Spanish (Mexico), Hindi, Arabic, Portuguese (Brazil), Bengali, Russian, Japanese, French, German, Korean, Turkish, Italian, Vietnamese, Indonesian, Urdu, Polish, Persian, Ukrainian and Dutch. The widget follows the Omarchy language (`omarchy language <code>`); other languages fall back to English. To add one, copy `i18n/en.json` to `i18n/<code>.json` (codes as in Omarchy's `locales.json`) and translate the values.

## Development

Edit the files, then try them without committing:

    ./install.sh    # copies the plugin into ~/.config/omarchy/plugins/oxidiu.omapowerdraw and validates it
    omarchy restart shell

Symlinks are not accepted by the plugin validator, hence the copy. If you installed with `omarchy plugin add`, that directory is a git clone and `install.sh` makes it dirty; undo with `git checkout -- . && git clean -fd` there before the next `omarchy plugin update`.

The repository is `omapowerdraw` and the plugin id (and so the install directory) is `oxidiu.omapowerdraw`.

## License

MIT, see [LICENSE](LICENSE).
