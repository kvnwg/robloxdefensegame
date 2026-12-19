# Slim wave card with START and AUTO inside (2026-12-17)

User asks: "the wave block on the top is too large and blocky. make it smaller and more out of the way." and
"autowave should be within the same block instead of having its own. but design it so it doesn't look cheap."
(D33 and D13 in CLAUDE.md; tokens `Data.UI.Hud.WaveCard`.)

## Before
`before_desktop_break.jpg`, `before_desktop_wave.jpg`: a 340 x 78 card with a world name label, plus a second 44 px
row under it: START WAVE in a break and an AUTO WAVE check box that stayed there in waves too, so the block was
about 128 px tall even in a wave.

## Plan
- One low card: the wave number is the loudest text, health is a thin bar, the rest is small and to the side.
- AUTO becomes a switch in the head row (a track and a white knob that slides), not a check box.
- START is not a second block: a green strip that opens at the card's foot in a break and closes in a wave, so in a
  wave the card is only its two rows. The strip is the game's studded green button, so it reads as the one thing to
  press.
- The world name moves into the wave row's tooltip.

## Round 1 (desktop)
`r1_desktop_break.jpg`, `r1_desktop_wave.jpg`: 264 x 61 in a wave, about 100 in a break.
- Critique: much smaller, but the AUTO switch off was dark on dark and read as a hole in the card.

## Round 2 (desktop)
`r2_desktop_auto_on.jpg`, `r2_desktop_auto_countdown.jpg`, `r2_desktop_gameover.jpg`: the off track is a lighter
grey (`Auto.OffTrack`) and the AUTO text 14 px; ON is the game's green with a lip. The countdown works; at GameOver
AUTO hides and the strip closes.
- Critique: during the AUTO countdown the strip looked the same as START, so nothing showed it was counting.

## Round 3 (desktop)
`r3_desktop_countdown_fill.jpg`: a light fill sweeps across the strip over the countdown (`Foot.FillTransparency`).

## Round 4 (phone, iPhone 17 Pro landscape)
`r4_phone_break.jpg`, `r4_phone_wave.jpg`: on touch the card never scales under 0.85 and the strip is 40 tall:
224 x 92 px in a break with a 211 x 34 px START (the old START row was 44 x 0.72 = 32 px tall on a phone), about
224 x 52 in a wave. `r4_phone_break_keyboard_layout.jpg` is the same screen after a key press in the emulator: a key
switches `PreferredInput` to keyboard and the HUD lays out for desktop (scale 0.72, strip 23 px) until the next tap.
That is the test tool, not the game.

## Round 5 (boss waves)
`r5_desktop_boss_overlap.jpg`: on wave 10 the red BOSS pill ran into the AUTO switch ("BOSAUTO"). A boss wave was
already marked four ways (skull icon, red WAVE N, red outline with a pulse, the boss bar under the card), so the pill
is gone. `r5_desktop_boss_wave100_fixed.jpg`: WAVE 100, the widest number, with room to spare.

## Not checked
- Co-op READY n/m needs two players (Test > Clients and Servers); the strip's text for it is the same code path as
  START and the countdown.

## Round 6 (2026-12-18): the START strip while the free rolls hold the first wave
User ask (2026-12-18): "the start of every map needs 20 rolls or else how tf will someone play" (D3 First Round Buff,
RunState `BuffHold`, TESTING "First wave waits for the 20 First Round Buff rolls").

While the free rolls hold the first wave, the strip is grey and reads "N FREE ROLLS LEFT". A lighter fill grows across
it as the rolls come. At 0 it turns green (START WAVE N); with AUTO WAVE on it counts "WAVE 1 IN 15s" instead.

**Measured** (`../day-2026-12-17/STUDIO.md` Part 13 item 3):
- Desert, admin start: 20 rolls with via=Buff about 1.5 s apart while Auto Roll was paused. The AUTO WAVE countdown
  started at 15 s once they were used.
- Grasslands, admin start at wave 82: "19 FREE ROLLS LEFT". A press with 9 left didn't start the wave. At 0 the strip
  turned green ("START WAVE 82"), and one press started the wave after 20 via=Buff rolls.
- CONTINUE from the wave-50 checkpoint: "19 FREE ROLLS LEFT", then "START WAVE 51", and one press started wave 51.
- No "[RunManager] First Round Buff hold lifted" warning in any of these.

**Round 6a (desktop and phone):**
- `first-round-strip-grey-desktop.jpg`: the admin start at wave 82 (WAVE 81, AUTO off), "19 FREE ROLLS LEFT", a thin
  lighter fill at the strip's left end.
- `first-round-counter-desktop.jpg`: the FIRST ROUND BUFF counter at 19 ROLLS.
- `first-round-strip-pressed-desktop.jpg`: 9 left, the fill at about half the strip, after a press that was refused.
  Its tooltip is still the old "Start the next wave when you're ready".
- `first-round-strip-autowave-desktop.jpg`: Desert, AUTO on, the rolls used: the green strip reads "WAVE 1 IN 15s".
  The Desert's "Scorching sun! Find shade or a room" hazard pill sits under the card.
- `first-round-strip-grey-phone.jpg`: Grasslands, WAVE 0, "14 FREE ROLLS LEFT". The text fits the strip at phone size,
  and the counter under Claim reads 14.
- **Critique:** the grey strip still looks like a button, and pressing it did nothing you could see. The toast that
  said why is held back since D34; only the Output had "[Toasts] held back (no pop-ups) toast: Your 9 free rolls come
  first". The tooltip didn't explain it either.

**Change (8e21595, `HUDController`):** a refused press shakes the strip no (-7, 6, -4, 2, 0 px, 0.045 s a step) with a
soft error sound. While the rolls hold the wave, the tooltip reads "Your free rolls come first: the wave can start once
they're used".

**Round 6b (phone): the shake broke the strip.**
`first-round-strip-shake-bug-phone.jpg` (frames 0.40 to 1.49 s): at 1.35 s the strip jumped up and to the left, half
off the card and over the health bar ("REE ROLLS LEFT", "OLLS LEFT"). It was still there in the last frame.
- **Why:** the tween moved the button. `growFx` re-anchors the button to its centre (`UIKit.centerPivot`) and takes
  every later Position written to it as a top-left one. So the shake threw the button half its size off and left it
  there.

**Fix (0db12fe, `HUDController`):** the shake moves the strip's frame (`WaveCtl`) from its own position and puts it
back at the end. The button isn't touched.

**Round 6c (phone):** `first-round-strip-shake-fixed-phone.jpg` (frames 1.36 to 1.70 s, "12 FREE ROLLS LEFT"). On the
phone video the strip's left edge went 172 -> 169, 168, 176, 173, 171, 173 -> 172 px over 1.43 to 1.63 s, and it ended
where it started.
- **Critique:** the shake is small on a phone, at most 4 px either way. Left as is; the error sound goes with it.

**On purpose:** when the rolls are used, the counter reads "0 ROLLS" (its empty style) until the wave starts, then it
goes (`../run-slots/hotbar-wave-24-phone.jpg` shows it).

**Round 6d (desktop):** `first-round-strip-tooltip-desktop.jpg`: the strip reads "5 FREE ROLLS LEFT" and hovering it
shows "Your free rolls come first: the wave can start once they're used".

**Not captured:** co-op ("TEAM IS ROLLING"); the 2-player tests are the user's.
