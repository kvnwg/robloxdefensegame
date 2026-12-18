#!/usr/bin/env python3
"""Pull the play log (Services.PlayLog, GameConfig.PlayLog) out of Studio's Output into CSVs for the balance model.

The server prints one line a wave per player, starting with "PLAYLOG," (the header with "PLAYLOG_HEADER,", one line a
run with "PLAYLOG_RUN,"). Give this script any text that holds those lines: Studio's log files
(%LOCALAPPDATA%\\Roblox\\logs on Windows, newest last), the Output window copied into a file, or the value of
ServerStorage.PlayLog / PlayLogRuns saved to a file.

  python tools/balance/playlog_extract.py <file>... --out tools/balance/measured/play-2026-12-18
    writes <out>.csv (one row a wave per player) and <out>-runs.csv (one row a run), and prints a summary
  python tools/balance/playlog_extract.py <file>...
    prints the summary only

Every server start prints the header again, so a "session" column (1, 2 ...) tells playtests apart (run numbers start
at 1 in each). Rows seen twice (the same log given twice, or a log and the Output copied from the same playtest) are kept once.
"""
import argparse
import csv
import io
import os
import sys

WAVE_TAG, HEAD_TAG, RUN_TAG = "PLAYLOG,", "PLAYLOG_HEADER,", "PLAYLOG_RUN,"
RUN_HEADER = "run,world,players,coop,first_wave,last_wave,end,minutes,admin"


def parse_line(text):
    return next(csv.reader(io.StringIO(text)))


def longest(header, new):
    """The header to map rows with. Columns are only ever added at the end (night on 2026-12-18), so the longest header
    seen fits every row: a row from an older log just ends sooner, and its missing columns read as empty."""
    return new if header is None or len(new) >= len(header) else header


def tagged(line, tag):
    """The text after tag when the line carries a play log row (a row starts with its run number), else None."""
    i = line.find(tag)
    while i >= 0:
        rest = line[i + len(tag):]
        if (i == 0 or not line[i - 1].isalnum()) and (tag == HEAD_TAG or rest[:1].isdigit()):
            return rest
        i = line.find(tag, i + 1)
    return None


def read(paths):
    header, waves, runs, seen = None, [], [], set()
    session = 0
    for path in paths:
        with open(path, encoding="utf-8", errors="replace") as f:
            lines = f.read().splitlines()
        plain = None  # a saved ServerStorage.PlayLog value: the header line, then bare rows
        for line in lines:
            head, run_row, wave_row = tagged(line, HEAD_TAG), tagged(line, RUN_TAG), tagged(line, WAVE_TAG)
            if head is not None:
                header = longest(header, parse_line(head))
                session += 1
                plain = None
            elif run_row is not None:
                row = parse_line(run_row)
                key = ("run", tuple(row))
                if key not in seen:
                    seen.add(key)
                    runs.append([str(max(session, 1))] + row)
            elif wave_row is not None:
                row = parse_line(wave_row)
                key = ("wave", tuple(row))
                if key not in seen:
                    seen.add(key)
                    waves.append([str(max(session, 1))] + row)
            elif line.startswith("run,p,t,world,wave,"):
                header = longest(header, parse_line(line))
                session += 1
                plain = "waves"
            elif line.startswith(RUN_HEADER):
                session += 1
                plain = "runs"
            elif plain and line.strip() and line[0].isdigit():
                row = parse_line(line)
                key = ("wave" if plain == "waves" else "run", tuple(row))
                if key not in seen:
                    seen.add(key)
                    (waves if plain == "waves" else runs).append([str(session)] + row)
    return header, waves, runs


def fnum(x):
    try:
        return float(x)
    except (TypeError, ValueError):
        return None


def summary(header, waves):
    if not header or not waves:
        print("no PLAYLOG rows found")
        return
    cols = ["session"] + header
    rows = [dict(zip(cols, r)) for r in waves]
    by_run = {}
    for r in rows:
        by_run.setdefault((r["session"], r["run"], r["p"]), []).append(r)
    print(f"{len(rows)} wave rows, {len(by_run)} player runs")
    for (session, run, p), rs in by_run.items():
        w0, w1 = rs[0], rs[-1]
        one = [fnum(r["one_hit"]) for r in rs if fnum(r["one_hit"]) is not None]
        life = [fnum(r["life"]) for r in rs if fnum(r["life"]) is not None]
        taken = [fnum(r["taken"]) for r in rs if fnum(r["taken"]) is not None]
        lost = sum(int(fnum(r["lost_t"]) or 0) for r in rs)
        admin = sorted({r["admin"] for r in rs if r["admin"]})
        # the admin MONSTERS sliders (m_hp, m_dmg at a wave's start; m_hp_end, m_dmg_end at its end): mon_hp and the
        # hits already include them, so a run played with them is not the game's own numbers
        slid = [r for r in rs if any((fnum(r.get(c)) or 1) != 1 for c in ("m_hp", "m_dmg", "m_hp_end", "m_dmg_end"))]
        sliders = sorted({f"HP x{fnum(r.get(c)) or 1:g} DMG x{fnum(r.get(d)) or 1:g}"
                          for r in slid for c, d in (("m_hp", "m_dmg"), ("m_hp_end", "m_dmg_end"))})
        # the share of each wave at night (column night, since 2026-12-18; older logs don't have it): monsters are
        # tougher at night, so say how many of the run's waves were mostly dark
        nights = [fnum(r.get("night")) for r in rs if fnum(r.get("night")) is not None]
        dark = sum(1 for x in nights if x >= 0.5)
        end = w1.get("end") or "-"
        print(
            f"  session {session} run {run} p{p}: {w0['world']} waves {w0['wave']}-{w1['wave']} ({end})"
            f" | died to the first hit {100 * sum(one) / max(len(one), 1):.0f}%"
            f" | monsters lived {sum(life) / max(len(life), 1):.1f} s"
            f" | worst wave took {100 * max(taken or [0]):.0f}% of health"
            f" | turrets lost {lost}"
            + (f" | {dark} of {len(nights)} wave(s) mostly at night" if dark else "")
            + (f" | admin: {', '.join(admin)}" if admin else "")
            + (f" | MONSTERS sliders on {len(slid)} wave(s): {', '.join(sliders)}" if slid else "")
        )


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="+")
    ap.add_argument("--out", help="path without extension, e.g. tools/balance/measured/play-2026-12-18")
    a = ap.parse_args()
    header, waves, runs = read(a.files)
    summary(header, waves)
    if a.out:
        if not header:
            sys.exit("no PLAYLOG_HEADER line found: nothing written")
        os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
        with open(a.out + ".csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(["session"] + header)
            w.writerows(waves)
        with open(a.out + "-runs.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(["session"] + RUN_HEADER.split(","))
            w.writerows(runs)
        print(f"wrote {a.out}.csv ({len(waves)} rows) and {a.out}-runs.csv ({len(runs)} rows)")


if __name__ == "__main__":
    main()
