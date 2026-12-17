# Rebirth steps count solo runs only: review (2026-12-17, PC)

Check 3i of `../BRIEF.md`.

## What it showed

- `r2-desktop-fresh.jpg`: a fresh profile reads "**Reach wave 50 solo** to rebirth. Resets Coins, dice and upgrades." over the bar "Solo: wave 0/50"; the REBIRTH button is grey.
- A solo Grasslands run, DEBUG `SetWave 49`, waves 49 and 50 finished: the toast "Rebirth unlocked! Open REBIRTH in the lobby" came as wave 50 ended.
- `r1-desktop-wave50-reached.jpg`: back in the lobby the bar is green, "Wave 50 reached solo", the button gold, and the Rebirth tile has its red dot.
- `r1-desktop-after-rebirth1.jpg`: after REBIRTH (it asks CONFIRM? first): Luck x1.5, Coins 0, and the next step "Clear World 1: Grasslands solo", "Solo: 0/1 worlds cleared".
- Five rebirths after DEBUG `UnlockWorlds`; a 6th answered `false Clear World 8: Sky Realm solo again to rebirth`.

## Round 1

- `r1-desktop-rebirth5-longest.jpg`: on a desktop the longest step fits on one line.
- `r1-phone-rebirth5-tiny-text.jpg`: on a phone the same line shrank to about 6 px to fit one line: unreadable.

## Fix

`RebirthPanel`: the requirement text wraps over two lines (40 px high instead of 24, `TextWrapped`), and the bar moved down 6 px and is 2 px thinner to make room. Short texts still sit on one line.

## Round 2

- `r2-phone-rebirth5-wrapped.jpg`: two lines at a readable size ("Clear World 8: Sky Realm solo again to rebirth. Resets / Coins, dice and upgrades.").
- `r2-desktop-rebirth5-longest.jpg`: on a desktop the longest text wraps into two lines at full size ("... Resets Coins, dice and / upgrades."). The short last line isn't pretty, but it is better than a smaller font.
- `r2-desktop-fresh.jpg`: the short text still sits on one line.

## Not checked

The co-op half (a co-op run to wave 50 toasts "Rebirth steps count solo runs only" and leaves "Solo: wave 0/50"). It needs two players in Test > Local Server, which the Studio tools can't start. The server decides co-op from the run's player count (`RunManager` `playerCount >= 2`), so it can't be faked with one player.
