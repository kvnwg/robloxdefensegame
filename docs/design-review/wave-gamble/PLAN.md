# Wave gamble: jump 5 ahead, lose and go back 10

The user, 2026-12-31: "wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go
back 10." It corrects how "allow them to gamble levels foward. they can jump forward 5 levels, but if they lose they go
back ten levels. and there's a 5 minute cooldown on the gamble" (2026-12-19) was built: as a 50/50 coin flip. The coin,
its odds and everything round it are gone. The wave you jump to is the gamble: you fight it.

Built in `src/` (cloud session, no Studio). Tests: `lune run tools/waves/gamble_tests.luau`. Drawing: `fight.jpg` (a
drawing from the game's sizes, colours and font, not a screenshot).

## How it plays

| You cleared | You press | You fight | Beat it: next is | Lose it: next is |
|---|---|---|---|---|
| wave 11 | JUMP TO WAVE 16 | 16 | 17 | 1 |
| wave 20 | JUMP TO WAVE 25 | 25 | 26 | 10 |
| wave 45 | JUMP TO WAVE 50 | 50 (a boss) | 51 | 35 |
| wave 97 | JUMP TO WAVE 99 | 99 | 100 | 87 |

- The number on the chip, on the wave card and on START is always the same wave: "back to 10" means START WAVE 10.
- A jump never goes past wave 99: the final wave is always played. After wave 98 there is nothing to jump over, so the chip
  isn't there (`MinJump` 2).
- Offered from the break after wave 11 (`FromWave`, was 10), so a loss always costs all 10.
- Pressing twice is the yes. There is no way back after it. START or AUTO WAVE starts the wave (the countdown starts again,
  so there is a whole break to get ready).

## What counts as losing

- You are down (solo: dead) while monsters are left or still to come.
- The wave clock runs out (D36; monsters that are stuck are removed first, as in any wave).
- You go down in the break after the press.
- You leave the game (below).

If the last monster is already dead when you go down, you won. A loss is never the end of the run and never touches what
could save a run: no Second Wind, no banked Revive, no revive offer, no game over card.

## After a loss

Monsters go, the card counts back (1.6 s), then you are back at the spawn, alive, with full health and the usual shield, off
any gun you manned. Turrets and structures stay as they are at that moment: what was destroyed stays destroyed. Then a break
opens before the wave you go back to, and it waits for START like any break.

## Rules kept, rules changed

| Rule | Now | Before (coin) |
|---|---|---|
| Cooldown | 5:00 from the press, and a full 5:00 again from how the wave went; kept in the save | 5:00 from the flip |
| Records, rebirth steps, quests | only a wave you beat counts; the press alone counts for nothing | a won flip counted waves nobody fought |
| Turret and structure slots | the highest wave you cleared keeps them, a loss takes none; the press gives none | a won flip gave them |
| Coins of skipped waves | none; replayed waves pay again; kills in the jump wave pay, won or lost | same |
| Augment picks | once a boss wave a run; a skipped boss wave gives none | same |
| Checkpoint, won | passing 25, 50 or 75 saves where you are (23 to 28 saves at 28) | same |
| Checkpoint, lost | saved where the loss put you, only if this run had one | same |
| Solo only | yes | yes |

**Leaving is losing.** The press moves this run's checkpoint to where a loss lands, so leaving in the jump wave (or right
after the press) and pressing CONTINUE starts at the wave a loss goes back to, with what stood at the press. Winning puts
the old checkpoint back (or saves the new one). A run without a checkpoint of its own (before wave 25) is lost by leaving, as
always. A checkpoint from an older run is never touched.

## On screen

- **Chip** (the break): gold "JUMP TO WAVE 25", under it "LOSE: BACK TO 10" in red. First press: the chip turns gold, "TAP
  AGAIN TO JUMP", 4 s run out along its foot. Second press: the wave card counts from 20 to 25 and the chip folds into a small
  tag, "LOSE: BACK TO 10", which stays through the wave next to the twist's tag.
- **Won:** the card turns green for a moment, the tag says "WAVE 25 BEATEN" for 2.2 s, then the chip counts the 5:00.
- **Lost:** the card turns red, its number counts back, the tag says "BACK TO WAVE 10" with its arrows turned round, for 2.8 s.
- No toast, no banner, no coin, no odds (D34). The word GAMBLE isn't on screen any more: the chip says what happens.

Two rounds on the drawing: round 1 laid a coloured sheet over the card for won and lost, which made the number and START hard to
read; now the card's own background turns and everything on it stays sharp. Round 1's phone card also ran out of the frame.

## Where

`GameConfig.WaveGamble` (numbers), `Util.WaveGambleRules` (rules shared with the chip), `Services.WaveGamble` (the jump, the
cooldown, the checkpoint), `Services.RunManager` (the wave, `loseJump`), `Services.CombatService:BackToSpawn`,
`Services.ProgressionService` (which checkpoint is this run's own), `Controllers.WaveGambleController`, `Data.UI.WaveGamble`,
`Controllers.HUDController` (the number). RunState: `GambleWave`, `GambleFrom`, `GambleBack`, `GambleStep`, `GambleAt`,
`GambleHold`. Admin TOOLS: "Gamble: ready now", "Gamble: lose this wave", "Gamble: beat this wave". Play log `gamble`: jumped /
beat / lost.

## Corner cases, written down

- After wave 11 a loss goes back to wave 1. If that run has its own checkpoint (it continued from one), a CONTINUE after
  leaving starts at wave 2, because a checkpoint can't be "before wave 1".
- An admin wave jump during a jump wave ends it: neither won nor lost, nothing counts.
