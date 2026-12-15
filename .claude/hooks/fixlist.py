"""Fix-list hooks for Claude Code (see "Read first" in CLAUDE.md and docs/FIXES.md).

Every user ask goes on docs/FIXES.md. These hooks keep its open lines in front of Claude:
  prompt   UserPromptSubmit: shows the open lines with every user message and notes the time.
  start    SessionStart (startup, resume, clear and after a compaction): shows the open lines.
  compact  PreCompact: tells the compaction summary to keep every user ask word for word.
  stop     Stop: once per turn, if docs/FIXES.md wasn't touched since the user's last message,
           or the reply lacks its "Still open" line, asks Claude to see to it before stopping.

Settings run it through a tiny `python -c` bootstrap, so the same command works in Git Bash,
PowerShell and sh. It never blocks a prompt: every error ends quietly with exit code 0, and
blocking a stop uses JSON, never exit code 2.
"""
import json
import os
import re
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FIXES = os.path.join(ROOT, "docs", "FIXES.md")
MAX_CHARS = 700    # one open line is cut to this length (its Check: comes last, so keep this generous)
FULL_BUDGET = 6000 # open lines are shown whole until the list reaches this many characters...
STUB_CHARS = 90    # ...then each further line only by its start, so none is left out
ALL_BUDGET = 9000  # past this, the rest are counted (hook context is capped at 10,000 characters)

PROMPT_RULE = (
    "Fix list (docs/FIXES.md): if this message asks for any fix, change or addition, even a small one "
    "or an \"also ...\", add one line per ask under ## Open before you start on it: the date, the user's "
    "words in quotes, and \"Check:\" how you will see it working. Move a line to Done only after you saw "
    "it working in Studio, with the proof. End your reply with one line: \"Still open: N (short names)\"."
)
START_RULE = (
    "This project logs every user ask in docs/FIXES.md (rules at the top of CLAUDE.md). Nothing on it may "
    "be dropped; only the user cancels a line."
)
COMPACT_RULE = (
    "Your context was just compacted, so details of earlier messages may be gone. docs/FIXES.md is the "
    "record of every user ask: read it before you go on. Nothing on it may be dropped."
)
SUMMARY_RULE = (
    "Keep every request, fix and correction the user gave in this conversation in the user's own words, "
    "each with its status (done and seen working / in progress / not started) and whether it is logged in "
    "docs/FIXES.md. Keep separate asks separate; never merge or drop one. Keep the task in progress and "
    "its exact next step."
)


def read_input():
    try:
        raw = sys.stdin.buffer.read().decode("utf-8", "replace")
        data = json.loads(raw) if raw.strip() else {}
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}


def open_lines():
    """The '- [ ]' lines under '## Open' in docs/FIXES.md, or None if there is no list."""
    try:
        with open(FIXES, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError:
        return None
    lines, inside = [], False
    for line in text.splitlines():
        if line.startswith("## "):
            inside = line[3:].strip().lower().startswith("open")
            continue
        item = line.strip()
        if inside and item.startswith("- [ ]"):
            lines.append(item[5:].strip())
    return lines


def open_block(lines):
    if not lines:
        return "Open lines in docs/FIXES.md: none."
    out = ["Open lines in docs/FIXES.md (%d):" % len(lines)]
    used, shortened = len(out[0]), False
    for n, item in enumerate(lines):
        if len(item) > MAX_CHARS:
            item, shortened = item[: MAX_CHARS - 3].rstrip() + "...", True
        if used + len(item) > FULL_BUDGET and len(item) > STUB_CHARS:
            item, shortened = item[: STUB_CHARS - 3].rstrip() + "...", True
        if used + len(item) > ALL_BUDGET:
            out.append("- ...and %d more: read docs/FIXES.md" % (len(lines) - n))
            break
        out.append("- " + item)
        used += len(item) + 3
    if shortened:
        out.append("(Lines ending in ... are cut short: read them whole in docs/FIXES.md.)")
    return "\n".join(out)


def state_file(data):
    sid = re.sub(r"[^A-Za-z0-9_.-]", "_", str(data.get("session_id") or "session"))[:80]
    folder = os.path.join(tempfile.gettempdir(), "claude-fixlist")
    return folder, os.path.join(folder, sid + ".json")


def emit(obj):
    # ASCII-only JSON, so no console code page can break it.
    sys.stdout.buffer.write(json.dumps(obj, ensure_ascii=True).encode("ascii"))
    sys.stdout.flush()


def context(event, text):
    emit({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}})


def on_prompt(data):
    try:
        folder, path = state_file(data)
        os.makedirs(folder, exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"prompt_at": time.time()}, f)
    except OSError:
        pass
    lines = open_lines()
    if lines is not None:
        context("UserPromptSubmit", PROMPT_RULE + "\n" + open_block(lines))


def on_start(data):
    lines = open_lines()
    if lines is not None:
        head = COMPACT_RULE if data.get("source") == "compact" else START_RULE
        context("SessionStart", head + "\n" + open_block(lines))


def on_compact(data):
    if open_lines() is None:
        return
    text = SUMMARY_RULE
    asked = data.get("custom_instructions")
    if isinstance(asked, str) and asked.strip():
        text = asked.strip() + "\n\nAlso: " + SUMMARY_RULE
    sys.stdout.buffer.write(text.encode("utf-8"))
    sys.stdout.flush()


def on_stop(data):
    if data.get("stop_hook_active"):
        return  # already continued once for this stop
    lines = open_lines()
    if lines is None:
        return
    try:
        with open(state_file(data)[1], encoding="utf-8") as f:
            prompt_at = float(json.load(f).get("prompt_at") or 0)
    except (OSError, ValueError, TypeError):
        return  # no user message seen by the prompt hook in this session
    try:
        touched = os.path.getmtime(FIXES) >= prompt_at - 1
    except OSError:
        touched = False
    asks = []
    if not touched:
        asks.append(
            "docs/FIXES.md wasn't touched since the user's last message. Re-read that message: if it asked "
            "for any fix, change or addition, add each ask under ## Open now, in the user's words. If you "
            "finished a line this turn, move it to Done with the proof."
        )
    reply = data.get("last_assistant_message")
    if lines and isinstance(reply, str) and "still open" not in reply.lower():
        asks.append("End your reply with one line: \"Still open: N (short names)\".")
    if asks:
        asks.append("If none of this applies, stop without mentioning it.")
        emit({"decision": "block", "reason": " ".join(asks)})


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    handler = {"prompt": on_prompt, "start": on_start, "compact": on_compact, "stop": on_stop}.get(mode)
    if handler is None:
        return
    data = read_input()
    try:
        handler(data)
    except Exception:
        pass


if __name__ == "__main__":
    main()
