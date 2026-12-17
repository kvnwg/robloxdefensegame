# Potion drops: Studio check and review (PC, 2026-12-17)

The scripts went into Studio with the batch sync (eb2558e). Checks from `BRIEF.md`, desktop (1450 × 772) and the
iPhone 17 Pro emulator in landscape (750 × 381).

## Checks

| # | Check | Result |
|---|---|---|
| 1 | Remote, Output | `Remotes.PotionDrop` exists; no `[PotionDrop]` warning; Output clean in three play sessions. |
| 2 | Drop Luck potion | Luck 1 → 2 at once (Luck chip x2), `RunBuff_Luck` = now + 60, log `[PotionDrops] <player> got a Luck Potion (+60s, 0 kills since their last drop, debug)`; the bottle, flash and the ringed "2x" slot counting down. |
| 3 | Last 10 s | The timer turns red from 0:10 and blinks; the slot goes at 0:00; Luck 4 → 2 and `RevealSeconds` 0.3 → 0.6 (a bought potion of each was still on). |
| 4 | Speed potion | `RevealSeconds` halves (1.2 → 0.6; 0.6 → 0.3 with a bought Speed potion on). Auto rolls in 20 s: 33 with the drop, 21 without (1.57x). With a bought Speed potion on, 1.55x is the expected figure; with none it is 1.7x, as the brief says. |
| 5 | Stacking | Each drop adds 60 s: 59 → 119 → 178 → 238 → 297 s, then the cap (300). Drops that land while a moment of the same potion is still playing only add to the timer (2 flashes for 6 quick drops). **Fixed:** a drop that only topped the timer up to 5:00 said "+3s"; it now says "2x Luck · MAX" (seen in game after the fix). |
| 6 | 100% drops | Toast "Potion drops: 100% a kill (debug)"; 32 kills gave 6 drops until both timers were at 5:00, then none. Pressed again: "Potion drops: 0.1% a kill". |
| 7 | 0.1% | Waves 70-82 killed with Kill all: 9,244 kills, 12 drops (1 in 770; gaps 832, 95, 951, 41, 1121, 1951, 166, 827, 262, 2394, 312, 173). With a 1-in-1,000 chance, 9.2 drops were expected, so this is within the noise. Near a full timer a drop only gets the room that is left (+30 to +56 s). |
| 8 | Rare pull | Pull 1K, then a drop 0.7 s later: no bottle in the world during the cutscene; the flash plays 0.5 s after it ends. A drop, then Pull 1K mid-flash: the flash goes the frame the cutscene comes up, and the slot just shows. (A drop sent under 0.3 s after Pull 1K is dropped by the debug remote's throttle, not by the game.) |
| 9 | Run end | Game over: `RunBuff_*` gone, Luck 4 → 2 (the bought potion stays), the drop slots gone. CONTINUE from the wave-75 checkpoint: no drop buffs. |
| 10 | Co-op | Not run (optional, needs Local Server with 2 players). |
| 11 | Phone | See round 1: the card now sits between the roll slot and the roll bar. The tray sits above the jump button beside the Luck chain and wraps to a second row (`phone-tray.jpg`: 2 bought potions over 2 drops and the chain). |
| 12 | Desktop, many buffs | Chain + 2 drops + 5 bought potions: 7 slots in one row right of FOCUS (25 px clear), the 8th wraps above; nothing touches the roll bar or STRUCTURES (`desktop-tray-full.jpg`). |

## Round 1 (phone)

`phone-flash-round1.jpg`: the card sat at 55% of the screen height, so on a 381 px tall screen its effect line ("2x
Roll Speed · 60s") ran over the roll bar's chip row (OFF / Coins / Luck) and couldn't be read.

**Fix** (`PotionDropController` flash, `Data.PotionDrops.Moment.Flash.BarGap` 8): the card still centres at
`CenterY`, but moves up until it clears the roll bar's top by 8 px when the bar is shown. On the phone the card now
spans 59-216 px with the bar at 224 (`phone-flash.jpg`). With a result in the roll slot (`phone-flash-with-slot.jpg`)
the bottle's glow reaches the slot's tier line, but the name, tier and odds stay readable, and the flash is gone after
1.2 s. Desktop is unchanged: the bar is far below.

## Round 2 (desktop and phone)

- **Tint on a bright world** (`desktop-flash.jpg`, Grasslands day): the wash reads as a quick colour pop and fades in
  0.4 s; it doesn't grey out the scene. At night (`desktop-flash-night.jpg`; the blue square in it is the billboard test
  described below) the green wash and edge glow are much stronger but the HUD stays readable. `Flash.Wash` stays 0.55.
- **Title over the tint:** the white-to-tint gradient with its dark stroke reads over the goblin horde and over the
  pale plaza. Kept.
- **Badge text at the smallest scale:** "2x" on the phone tray slots is small but readable thanks to its dark badge.
  Kept.
- **The bottle far away:** at 60 studs it is about 55 px with its glow (`desktop-bottle.jpg`, `desktop-bottle-pop.jpg`)
  and easy to follow into the player. `Pop.Size` and `MinPixels` stay.
- **Drop vs bought potion:** drop slots have the coloured ring and the "2x" badge and count m:ss; bought potions have
  neither and count "14m 45s". Clear at both sizes.
- **Left as is:** on the desktop tray, the bought potions' "14m 45s" labels nearly touch each other
  (`desktop-tray-full.jpg`). That's the tray's existing label format for bought potions, not part of this change.

## Studio doesn't capture AlwaysOnTop billboards

In every capture the bottle was missing, only its light beam showed. A test (`studio-alwaysontop-test.jpg`): a blue
billboard square shows, while a red one with `AlwaysOnTop` doesn't, wherever it is parented. Damage numbers (also
AlwaysOnTop) never show in captures either, even under heavy turret fire (`../hit-react/flash-desktop-day.jpg`). So
the bottle shots were taken with `AlwaysOnTop` switched off on the bottle for the capture only, and with its hover
and flight slowed down so the capture could catch it; both were put back. The game itself is unchanged. Whether
AlwaysOnTop billboards (the bottle, damage numbers, coin markers) show on a real screen needs a look by eye.
