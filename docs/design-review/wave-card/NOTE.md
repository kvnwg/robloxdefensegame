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
