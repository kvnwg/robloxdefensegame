# Batch 2026-12-16: brief for the PC session

Built in the cloud session; nothing here has been seen in Studio yet. Work through the parts in order. For each:
put it into Studio, playtest, fix any Output errors, take the screenshots, then update `docs/FIXES.md` (move a line to
Done only with the proof), `docs/TESTING.md` is already updated, back up Studio to `src/`, run
`python tools/verify_export.py`, commit and push.

**How to put a changed script into Studio:** Studio is the source of truth. For every file listed, compare the
Studio script with `src/` at the commit before the change (`git show <commit>~1:<path>`). If they match, paste the
new `src/` file. If they don't (Studio has edits that never reached `src/`), apply only the diff
(`git show <commit> -- <path>`) by hand.

## Part A: items land silently (commit d27638e)
FIXES line: "the sound needs to be removed when u roll a regular item. the ticking should still be there, but the
ding needs to be removed. keep it for the luck rolls though" (and the older 2026-12-15 line it corrects).
- Files: `ReplicatedStorage.Shared.Data.Audio` (`Audio.Landing.Sound = false`),
  `StarterPlayerScripts.Controllers.AudioController` (`ItemLandingSound()`),
  `StarterPlayerScripts.Controllers.RevealController` (asks it before the ding, the tier sounds, the twin, the poof).
- Check: docs/TESTING.md "Items land silently, Luck badges KACHING". Log every sound for 30 rolls (wrap
  `AudioController.Play` / `PlayTier` / `PlayReveal` to print the name and `os.clock()`): between ticks only badge
  sounds and cutscenes. Then the user confirms by ear: close both sound lines only after they do.

## Part B: rolls show base odds (commit 400a226)
FIXES line: "never put the luck adjusted rate when ur rolling. always puit what it would be when u have 0 luck".
- Files: `RevealController` (fillItem, ticker), `PullCutscene` (OddsStamp), `NotifyController` (BigPull message),
  `ServerScriptService.Services.RollService` (announce sends `Chance`).
- Check: docs/TESTING.md "Rolls show base odds, never Luck-adjusted". Screenshot an item in the slot with a big Luck
  next to its Index tile (Luck toggle off): same "1 in N".

## Part C: roll slot stays centred (commit 7475d8b)
FIXES line: "in certain scenarios, the rolled it apepars top left of the centre and is cut off by the top of the
screen".
- File: `RevealController` (content anchored on its centre, `popTo`, `applyHome` cancels running moves).
- Check: docs/TESTING.md "Roll slot stays centred", every step at desktop size and on the iPhone emulator, screenshots
  to `docs/design-review/roll-slot/` with a short NOTE.md. If any step still shows the result off-centre or cut off,
  find out why (print `anchor.AbsolutePosition`, `content.AbsolutePosition`, `popScale.Scale`, `zoomed`, `groupN`
  when it happens) and fix it before closing the line.

## Still coming in this batch
Nine builders are still working (fortress stacking, hit flash, upgrades screen + Magnet, potion drops, turret
manning, roll gating + pass, Run Shop removal + Run Stats, lanterns out + spiked rings, Creator Store structure
scout). Their parts get added here when they are merged.
