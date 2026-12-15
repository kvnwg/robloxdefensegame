# Recover every ask that was dropped

The user, 2026-12-15: "what about my previous prompts that it didnt fix, can we get it do to them?"

Long sessions summarize the older chat, and a fix said once can drop out of the summary. But Claude Code saves every
session on this PC as a transcript, with every message the user typed, including the ones typed while Claude was busy
(those were lost most often). This pass reads them all, puts every ask that isn't done on `docs/FIXES.md`, and then
works through the list.

The cloud session already did this for its own chat (54 messages): its open asks are on `docs/FIXES.md`. Only the
sessions saved on this PC are left.

## Steps
1. **Make the list.** From the repository folder, run `python tools/collect_asks.py`. It reads every session saved
   under `%USERPROFILE%\.claude\projects` for this game (folders whose name has "roblox" or "roll") and writes every
   message the user typed, oldest first and numbered, to `.claude/asks-history.local.md`, with Claude's last reply
   under each.
   - It prints every project folder it found. If another one holds sessions about this game, run it again and name
     every folder to read: `python tools/collect_asks.py <folder> <folder> ...`.
   - **Private:** that file holds the user's own words, and this repository is public. Git ignores `*.local.md`.
     Never commit it, and never copy whole messages into a committed file.
2. **Read every message,** in parts if the file is long. Don't skim: one message can hold several asks ("also ..."),
   and a later message can change an earlier one.
   - Long prompts the user pasted from the cloud session became the phase and pass checklists in `docs/BUILT.md`.
     Check that their items are ticked there instead of re-reading every sentence; an unticked item is OPEN.
3. **Write the triage** in `.claude/asks-triage.local.md` as you go, one entry per ask, in order, so a summarized
   context can pick up where it stopped. Each entry starts with the message number (`#12`, or `#12a`, `#12b` for
   several asks in one message) and one of:
   - `#12: not an ask (...)`: a question, chat, setup help or pasted output.
   - `#12: done: <where it lives and how it was seen working>`: a commit, a D-section in CLAUDE.md, an entry in
     `docs/BUILT.md`, a line in `docs/design-review/request-check.md`, review screenshots. Claude saying it was done
     is not proof.
   - `#12: replaced by #40 (...)`: the user changed their mind later (for example Cash became Coins, D17). The later
     ask wins.
   - `#12: OPEN "<the user's words>"`, after adding the ask to `docs/FIXES.md` with the same quoted words.
4. **When in doubt, it's OPEN.** In particular:
   - The user asked for the same thing twice, or said it still doesn't work: the first fix didn't take. It stays
     OPEN until you see it working in a playtest now.
   - You can't find where it lives in the game.
   - Only part of it was done: OPEN for the rest.
5. **Add each OPEN ask to `docs/FIXES.md`** under Open, the way its rules say: the date it was asked, the user's words
   in quotes (just the ask), and **Check:** how you will see it working.
6. **Check the triage:** run `python tools/collect_asks.py --check`. It lists every message with no entry, any entry
   it can't read, and any OPEN ask whose quoted words aren't on `docs/FIXES.md`. Repeat until it says every message
   is accounted for.
7. **Commit and push `docs/FIXES.md`** (never the `.local.md` files). Tell the user in a few lines: how many messages
   and asks, how many are done, replaced and open, and the open ones by short name.
8. **Work through the open lines,** oldest first unless the user picks the order. For each one: build it, playtest it
   in Studio, screenshot it, then move the line to Done with the proof and the commit. When the list from this pass
   is empty, move the line for this pass to Done too.

Do the reading yourself, not in subagents: deciding what is done needs the whole history and the game in view.
