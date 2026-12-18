#!/usr/bin/env python3
"""Power sampler for the oxidiu.omapowerdraw bar widget.

Every 2 s prints  "<watts> <source> <today_joules> <month_joules>".
Every 30 s (and at start) also prints "hist <json>" with kWh per month for the
last 12 months and per year, for the widget's chart.

Sources: battery discharge (whole system), otherwise CPU package RAPL.
Daily totals persist in $XDG_STATE_HOME/oxidiu-powerdraw/daily.json.
"""
import glob
import json
import os
import re
import signal
import stat
import sys
import tempfile
import time

TICK = 2.0
FLUSH_EVERY = 30.0
STATE_DIR = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "oxidiu-powerdraw")
DAILY_FILE = os.path.join(STATE_DIR, "daily.json")


def read(path, default=None):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


def find_rapl():
    for zone in sorted(glob.glob("/sys/class/powercap/intel-rapl:[0-9]*")):
        if (read(zone + "/name") or "").startswith("package-") and read(zone + "/energy_uj") is not None:
            wrap = read(zone + "/max_energy_range_uj")
            return zone + "/energy_uj", float(wrap) if wrap else 0.0
    return None, 0.0


def find_battery():
    for b in sorted(glob.glob("/sys/class/power_supply/*")):
        if read(b + "/type") == "Battery" and os.path.exists(b + "/voltage_now"):
            return b
    return None


MAX_BYTES = 1 << 20
MAX_DAYS = 20000
DAY_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def load_daily():
    try:
        fd = os.open(DAILY_FILE, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        with os.fdopen(fd, "rb") as f:
            if not stat.S_ISREG(os.fstat(f.fileno()).st_mode):
                return {}
            raw = f.read(MAX_BYTES + 1)
        if len(raw) > MAX_BYTES:
            return {}
        data = json.loads(raw.decode("utf-8"))
        out = {}
        for k, v in data.items():
            if isinstance(k, str) and DAY_RE.match(k) and isinstance(v, (int, float)) and 0 <= v < 1e12:
                out[k] = float(v)
            if len(out) >= MAX_DAYS:
                break
        return out
    except (OSError, ValueError, AttributeError, UnicodeDecodeError):
        return {}


def save_daily(daily):
    os.makedirs(STATE_DIR, mode=0o700, exist_ok=True)
    if os.path.islink(STATE_DIR):
        raise OSError("state dir is a symlink")
    fd, tmp = tempfile.mkstemp(prefix="daily.", suffix=".tmp", dir=STATE_DIR)
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(daily, f, separators=(",", ":"))
        os.replace(tmp, DAILY_FILE)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def history(daily, now):
    months = {}
    years = {}
    for day, joules in daily.items():
        months[day[:7]] = months.get(day[:7], 0.0) + joules
        years[day[:4]] = years.get(day[:4], 0.0) + joules
    y, m = now.tm_year, now.tm_mon
    last12 = []
    for i in range(11, -1, -1):
        mm = m - i
        yy = y
        while mm < 1:
            mm += 12
            yy -= 1
        key = "%04d-%02d" % (yy, mm)
        last12.append([key, round(months.get(key, 0.0) / 3.6e6, 4)])
    first = min([int(k) for k in years] + [y])
    year_list = [["%04d" % yy, round(years.get("%04d" % yy, 0.0) / 3.6e6, 4)] for yy in range(first, y + 1)]
    return {"months": last12, "years": year_list}


def main():
    rapl, wrap = find_rapl()
    battery = find_battery()
    daily = load_daily()
    dirty = False

    def flush(*_):
        if dirty:
            try:
                save_daily(daily)
            except OSError:
                pass
        if _:
            sys.exit(0)

    signal.signal(signal.SIGTERM, flush)
    signal.signal(signal.SIGINT, flush)

    prev = float(read(rapl, 0)) if rapl else 0.0
    prev_t = time.time()
    last_flush = 0.0
    print("hist " + json.dumps(history(daily, time.localtime())), flush=True)

    while True:
        time.sleep(TICK)
        now_t = time.time()
        dt = now_t - prev_t
        prev_t = now_t
        cur = float(read(rapl, 0)) if rapl else 0.0
        delta, prev = cur - prev, cur
        if delta < 0:
            delta += wrap if wrap else 0.0
        status = read(battery + "/status") if battery else None

        if status == "Discharging":
            raw = read(battery + "/power_now")
            if raw is not None:
                watts = abs(float(raw)) / 1e6
            else:
                watts = abs(float(read(battery + "/voltage_now", 0)) * float(read(battery + "/current_now", 0))) / 1e12
            source = "battery"
        elif rapl:
            watts = max(delta, 0.0) / 1e6 / dt if dt > 0 else 0.0
            source = "rapl"
        else:
            watts, source = 0.0, "none"

        local = time.localtime(now_t)
        # A long gap (suspend) is not counted as energy used.
        day = time.strftime("%Y-%m-%d", local)
        if 0 < dt <= 3 * TICK:
            daily[day] = daily.get(day, 0.0) + watts * dt
            dirty = True
        today = daily.get(day, 0.0)

        month_prefix = time.strftime("%Y-%m", local)
        month = sum(v for k, v in daily.items() if k.startswith(month_prefix))
        print("%.3f %s %.1f %.1f" % (watts, source, today, month), flush=True)

        if now_t - last_flush >= FLUSH_EVERY:
            last_flush = now_t
            if dirty:
                try:
                    save_daily(daily)
                    dirty = False
                except OSError:
                    pass
            print("hist " + json.dumps(history(daily, local)), flush=True)


if __name__ == "__main__":
    main()
