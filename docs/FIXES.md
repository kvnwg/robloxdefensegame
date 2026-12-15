# Fix list

Every fix, change or addition the user asks for goes on this list **before** any work on it starts.
Long sessions summarize the older chat, and a fix said once drops out; this file doesn't. It wins over memory and over any plan.
The hooks in `.claude/settings.json` show the open lines with every user message and after every compaction.

## How to use it
1. **Log first.** One line per ask under Open, newest first: the date, the user's words in quotes, then **Check:** how you
   will see it working. A message with three asks gets three lines.
2. **Done means seen working.** Move a line to Done only after you saw it work in a Studio playtest. Add the proof
   (screenshot path or what the playtest showed) and the commit. Code alone is not proof.
3. **Never drop a line.** If you can't do one, or it clashes with another ask, keep it under Open with **Blocked:** and
   the reason, and tell the user. Only the user cancels a line (move it to Done as "Cancelled by the user").
4. **End every reply with one line:** `Still open: N (short names)`.
5. **Subagents can't see the chat.** Paste the lines a subagent works on into its prompt. Only the main session edits this file.
6. **Both sessions use it.** The cloud session adds lines here too; treat them the same.

## Open
- [ ] **2026-12-15** "it just fucking ignores or forgets prompts and fixes i tell it": this list, the hooks in `.claude/settings.json` and a CLAUDE.md cut from 226K to 70K characters (commit 43ad250). **Check:** on the PC, after the pull and a restart, every user message comes with "Open lines in docs/FIXES.md" and every reply ends with "Still open: ...".
- [ ] **2026-12-15** "the most dramatic animation u can think of 1 in 1000, and then a even crazier one for 1 in 10 000": build the SURGE and CATACLYSM cutscenes from `docs/design-review/roll-cutscene/BRIEF.md` (its §0 thresholds are already in Studio, commit 421622a). **Check:** the brief's "Done when" list, with screenshots in that folder.

## Done
- [x] **2026-12-15** "make it 1 in 1000": the rare-pull cutscene plays from 1 in 1K for the player (D18). Proof: commit c9a70eb, copied into Studio in commit 421622a.
