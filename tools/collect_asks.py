"""List every message the user typed to Claude Code for this game, oldest first.

Claude Code keeps every session as a .jsonl transcript under ~/.claude/projects/<folder>/.
Long sessions get summarized and a fix said once can drop out of the summary, but the
transcript keeps every message, including ones typed while Claude was busy. This script reads
them all and writes one numbered list, so each ask can be checked against docs/FIXES.md.

The list holds the user's own words, so it goes to .claude/asks-history.local.md, which git
ignores: this repository is public. Never commit it.

Usage (from the repository folder):
  python tools/collect_asks.py                  project folders whose name has "roblox" or "roll"
  python tools/collect_asks.py --all            every project folder
  python tools/collect_asks.py PATH ...         these folders or .jsonl files
Options:
  --since 2026-12-14   only messages from that day on (local time)
  --out FILE           where to write the list
  --reply N            characters of Claude's reply shown under each message (default 400, 0 = none)

Checking the triage (see docs/RECOVER-ASKS.md):
  python tools/collect_asks.py --check
reads the list and .claude/asks-triage.local.md (one entry per message: "#12: not an ask ...",
"#12: done: <proof>", "#12: replaced by #40 ...", "#12a: OPEN "<the user's words>" ..."), and reports
every message with no entry, every entry it can't read, and every OPEN ask whose quoted words are not
in docs/FIXES.md. It exits with 1 until there are none.
"""
import argparse
import datetime
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_OUT = os.path.join(ROOT, ".claude", "asks-history.local.md")
DEFAULT_TRIAGE = os.path.join(ROOT, ".claude", "asks-triage.local.md")
FIXES = os.path.join(ROOT, "docs", "FIXES.md")
ENTRY = re.compile(r"^\s*(?:[-*]\s*)?#(\d+)([a-z]?)\s*[:.)-]\s*(.*)$")
KINDS = ("not an ask", "done", "replaced", "open")
NAME_HINTS = ("roblox", "roll")
SYNTHETIC = ("<command-name>", "<command-message>", "<command-args>", "<local-command", "<bash-input>",
             "<bash-stdout>", "<bash-stderr>", "<task-notification>", "<agent-message", "[Request interrupted",
             "Caveat: The messages below")
REMINDER = re.compile(r"<system-reminder>.*?</system-reminder>", re.S)
SAME_WINDOW = 15 * 60  # the same text again within 15 minutes is one message (queued, then delivered)


def config_dir():
    return os.environ.get("CLAUDE_CONFIG_DIR") or os.path.join(os.path.expanduser("~"), ".claude")


def find_sources(args):
    base = os.path.join(config_dir(), "projects")
    every = sorted(d for d in glob.glob(os.path.join(base, "*")) if os.path.isdir(d))
    if args.paths:
        dirs = args.paths
    elif args.all:
        dirs = every
    else:
        dirs = [d for d in every if any(h in os.path.basename(d).lower() for h in NAME_HINTS)]
    if every:
        print("Project folders in %s (a folder is named after the folder Claude Code ran in):" % base)
        for d in every:
            n = len(glob.glob(os.path.join(d, "*.jsonl")))
            print("  %-50s %3d sessions%s" % (os.path.basename(d), n, "   <- read" if d in dirs else ""))
    files = []
    for p in dirs:
        if os.path.isfile(p):
            files.append(p)
        else:
            files.extend(sorted(glob.glob(os.path.join(p, "*.jsonl"))))  # top level only: no subagents
    return files


def when(ts):
    try:
        return datetime.datetime.fromisoformat(ts.replace("Z", "+00:00")).astimezone()
    except Exception:
        return None


def text_of(content):
    if isinstance(content, str):
        return content
    out = []
    for b in content or []:
        if not isinstance(b, dict):
            continue
        kind = b.get("type")
        if kind == "text":
            out.append(b.get("text") or "")
        elif kind == "tool_result":
            return None  # a tool result, not something the user typed
        elif kind:
            out.append("[" + kind + "]")
    return "\n".join(out)


def clean(text):
    if text is None:
        return ""
    text = REMINDER.sub("", text).strip()
    if not text or text.startswith(SYNTHETIC):
        return ""
    return text


def human(origin, entry):
    if isinstance(origin, dict) and origin.get("kind"):
        return origin.get("kind") == "human"
    return not (entry.get("isMeta") or entry.get("isCompactSummary") or entry.get("isVisibleInTranscriptOnly"))


def read_file(path):
    """Messages the user typed in one transcript, each with Claude's last reply before the next one."""
    session = os.path.splitext(os.path.basename(path))[0]
    msgs, last = [], None
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            try:
                d = json.loads(line)
            except Exception:
                continue
            kind = d.get("type")
            text, how = None, None
            if kind == "user" and human(d.get("origin"), d):
                text, how = clean(text_of((d.get("message") or {}).get("content"))), "typed"
            elif kind == "attachment":
                a = d.get("attachment") or {}
                if a.get("type") == "queued_command" and human(a.get("origin"), a):
                    text, how = clean(text_of(a.get("prompt"))), "typed while Claude was busy"
            elif kind == "assistant" and last is not None:
                for b in (d.get("message") or {}).get("content") or []:
                    if isinstance(b, dict) and b.get("type") == "text" and (b.get("text") or "").strip():
                        last["reply"] = b["text"].strip()
            if text:
                t = when(d.get("timestamp") or (d.get("attachment") or {}).get("timestamp") or "")
                last = {"text": text, "how": how, "time": t, "session": session, "reply": ""}
                msgs.append(last)
    return msgs


def dedupe(msgs):
    out = []
    for m in msgs:
        twin = None
        for o in reversed(out[-6:]):
            if o["session"] == m["session"] and o["text"].strip() == m["text"].strip():
                if o["time"] and m["time"] and abs((m["time"] - o["time"]).total_seconds()) <= SAME_WINDOW:
                    twin = o
                    break
        if twin:
            if m["how"] != "typed":
                twin["how"] = m["how"]
            twin["reply"] = m["reply"] or twin["reply"]
        else:
            out.append(m)
    return out


def norm(text):
    text = text.replace("\u201c", '"').replace("\u201d", '"').replace("\u2019", "'").replace("\u2018", "'")
    return " ".join(text.lower().split())


def ranges(numbers):
    out, start = [], None
    for i, n in enumerate(numbers):
        if start is None:
            start = n
        if i + 1 == len(numbers) or numbers[i + 1] != n + 1:
            out.append("#%d" % start if start == n else "#%d-#%d" % (start, n))
            start = None
    return ", ".join(out)


def check(args):
    try:
        with open(args.out, encoding="utf-8") as f:
            numbers = [int(n) for n in re.findall(r"^### #(\d+) ", f.read(), re.M)]
    except OSError:
        print("No list at %s: run the script without --check first." % args.out)
        return 1
    try:
        with open(args.triage, encoding="utf-8") as f:
            triage = f.read()
    except OSError:
        print("No triage at %s yet: write one entry per message (docs/RECOVER-ASKS.md)." % args.triage)
        return 1
    try:
        with open(FIXES, encoding="utf-8") as f:
            fixes = norm(f.read())
    except OSError:
        fixes = ""
    seen, counts, unreadable, unlisted = set(), dict.fromkeys(KINDS, 0), [], []
    for line in triage.splitlines():
        m = ENTRY.match(line)
        if not m:
            continue
        tag, rest = "#" + m.group(1) + m.group(2), m.group(3).strip()
        seen.add(int(m.group(1)))
        kind = next((k for k in KINDS if rest.lower().startswith(k)), None)
        if kind is None:
            unreadable.append(tag)
            continue
        counts[kind] += 1
        if kind == "open":
            quote = re.search(r'"([^"]{4,})"', rest.replace("\u201c", '"').replace("\u201d", '"'))
            if not quote or norm(quote.group(1)) not in fixes:
                unlisted.append(tag)
    missing = [n for n in numbers if n not in seen]
    print("%d messages in the list; %d entries: %d not an ask, %d done, %d replaced, %d open."
          % (len(numbers), sum(counts.values()), counts["not an ask"], counts["done"], counts["replaced"],
             counts["open"]))
    if missing:
        print("No entry yet for: " + ranges(missing))
    if unreadable:
        print("Entries that don't start with not an ask / done / replaced / OPEN: " + ", ".join(unreadable))
    if unlisted:
        print("OPEN entries whose quoted words are not in docs/FIXES.md: " + ", ".join(unlisted))
    if missing or unreadable or unlisted:
        return 1
    print("Every message is accounted for, and every open ask is on docs/FIXES.md.")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("paths", nargs="*")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--since")
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--reply", type=int, default=400)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--triage", default=DEFAULT_TRIAGE)
    args = ap.parse_args()
    if args.check:
        return check(args)

    files = find_sources(args)
    if not files:
        print("No transcripts found under " + os.path.join(config_dir(), "projects") +
              ". Pass the folder that holds the .jsonl files.")
        return 1
    msgs = []
    for p in files:
        msgs.extend(read_file(p))
    far = datetime.datetime.min.replace(tzinfo=datetime.timezone.utc)
    msgs.sort(key=lambda m: m["time"] or far)
    msgs = dedupe(msgs)
    if args.since:
        day = datetime.date.fromisoformat(args.since)
        msgs = [m for m in msgs if m["time"] and m["time"].date() >= day]

    sessions = sorted({m["session"] for m in msgs})
    busy = sum(1 for m in msgs if m["how"] != "typed")
    lines = [
        "# Every message typed to Claude Code for this game",
        "",
        "Made by `tools/collect_asks.py` on %s. %d messages in %d sessions; %d were typed while Claude was busy."
        % (datetime.datetime.now().strftime("%Y-%m-%d %H:%M"), len(msgs), len(sessions), busy),
        "Private: the user's own words. Never commit this file (the repository is public).",
        "",
        "Sources:",
    ]
    lines += ["- " + p for p in files]
    day = None
    for n, m in enumerate(msgs, 1):
        t = m["time"]
        if t and t.date() != day:
            day = t.date()
            lines += ["", "## " + day.isoformat()]
        stamp = t.strftime("%Y-%m-%d %H:%M") if t else "time unknown"
        lines += ["", "### #%d · %s · session %s · %s" % (n, stamp, m["session"][:8], m["how"]), ""]
        lines += ["> " + l if l.strip() else ">" for l in m["text"].splitlines()]
        if args.reply and m["reply"]:
            r = " ".join(m["reply"].split())
            if len(r) > args.reply:
                r = r[: args.reply].rstrip() + " ..."
            lines += ["", "Claude's last reply before the next message: " + r]

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("%d messages from %d sessions (%d typed while Claude was busy) written to %s"
          % (len(msgs), len(sessions), busy, args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
