# Wave clock: plan (2026-12-19)

User ask: "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are alive in red and visible
through walls" (the 2026-12-19 line in `docs/FIXES.md`).

Written before building, per the Design quality bar. Nothing here has been seen in Studio yet; the PC session takes
the screenshots listed at the end and writes the critique rounds into `NOTE.md` in this folder.

## What has to read at a glance
During a wave the player must see, without hunting for it, how long is left to clear it, and must see the danger
when it gets close. The wave card (D33) is the one place the eye already goes for "this wave": WAVE N, your health,
enemies left. The clock belongs there, not in a new box somewhere else.

## Where it goes on the card, and why
The slim card (264 x 61 in a wave) has two rows: the head (WAVE N, AUTO switch) and the health row (heart, thin
health bar, enemies left, day / night). Neither row has room:
- head row: WAVE 100 already takes about 160 of its 156 + 92 px, and the AUTO switch must stay usable in a wave
  (it decides whether the next wave starts by itself);
- health row: the bar is already only 144 px wide; the side column holds enemies and day / night.

So the clock is a **third row at the card's foot, only while a wave is live**: the same slot the START strip uses in
the break. The foot of the card is then always "what's next": the time left in a wave, START WAVE in a break.

```
 [wave] WAVE 37                     AUTO [o  ]
 [♥] [██████████ 100/100 ]          [👾] 50 [☀]
 1:47 [█████████████████░░░░░░░░░░░░░░░░░░░░]
```

- **The number** (m:ss) at the left, in the display font (`UIKit.Fonts.Display`, Montserrat Heavy), 18 px (20 on
  touch), white with the HUD's ink stroke. It is the second loudest text on the card after WAVE N (24 px), louder than
  the 11-14 px health and enemy text. Fixed-width box (left-aligned) so the bar doesn't move as the digits change.
- **The time bar** to its right, to the card's right padding: the health bar's own treatment (Well back, ink outline,
  rounded, fill with the glossy lip), 8 px tall (10 on touch). Its fill drains from the right as time runs out, so
  the shrinking end burns down towards the number. Fill colour: a quiet light grey (`TextDim`), so it doesn't compete
  with health (green), coins (gold) or the boss bar (red) until it matters.
- **No icon.** The icon pack has no clock (`Timer` is a sparkle) and emoji icons are banned. A ticking m:ss number
  with a draining bar reads as a timer on its own.
- Height: row 20 px (24 on touch) under a 6 px gap, so the card is 88 px tall in a wave (61 before), 100 in a break
  (unchanged). The roll slot only avoids the card sideways (`Slot.AvoidLeft`), so a taller card doesn't move it.

## The three looks
1. **Counting** (more than 0:30 left): white number, grey fill.
2. **Alert** (0:30 left and less, the moment the monsters start glowing red through walls): the number and the fill
   turn red (`T.Color.Red`). The number punches once (1.3x, 0.3 s, Back easing) as it turns, so the clock and the
   red monsters arrive together; after that each second gives it a small tick (1.08x, 0.22 s). Nothing flashes or blinks.
3. **Paused** (a rare-pull cutscene, the revive offer): the number and the fill dim (`TextFaint`) and a small PAUSED
   caption sits over the bar. The number doesn't move.

No toast, no banner (D34) and no new sound: the red glow and the red clock are the warning.

## Motion
- Wave starts: the row appears with the card growing at its foot (the START strip's own tween: 0.24 s Back open,
  0.16 s Quad close). Wave cleared: the row goes and the START strip opens in the same slot.
- Alert punch and second ticks as above; all within the 0.15-0.3 s rule.

## Phone
Touch keeps the card at 0.85 or more (`WaveCard.TouchMinScale`): the row is 24 x 0.85 = 20 px tall on screen with a
17 px number. The card stays in the top-left corner beside the Roblox buttons; it grows downward only.

## The red glow (not UI, but it goes with it)
One `Highlight` (DepthMode AlwaysOnTop) on the monsters' container (`workspace.Enemies`, now a Model): red fill at
0.55 transparency so the monster still reads under it, solid red outline. It fades in over 0.3 s at 0:30 and out when
the wave ends. Dying monsters leave the container (`workspace.DyingEnemies`), so they lose the glow and the white
kill flash still shows. It also fades out while a rare-pull cutscene of yours plays (the clock waits for it, and
the cutscene keeps its own look). An enraged boss's own glow turns see-through-walls too while the alert is on (a
Highlight on the boss wins over the container's). Fallback (data switch `UI.MonsterAlert.Mode = "PerMonster"`): one Highlight each on the 24
monsters nearest the camera, if the container glow doesn't draw.

## Screenshots for the PC (desktop 1920 x 1080 or the Studio window, and phone: iPhone landscape in the Device emulator)
1. `r1_desktop_clock.jpg`: a wave live at about 1:45.
2. `r1_desktop_alert_room.jpg`: 0:30 or less, from inside a room: monsters outside glow red through its walls.
3. `r1_desktop_alert_far.jpg`: the same from far away: monsters behind hills glow red.
4. `r1_desktop_paused.jpg`: a CATACLYSM during a wave (admin TOOLS "Pull 10K"): the clock reads PAUSED.
5. `r1_desktop_boss.jpg`: wave 10 or 20: the clock row above the boss bar.
6. `r1_desktop_wave100.jpg`: wave 100 shows 2:30.
7. `r1_desktop_timeup.jpg`: the TIME'S UP card.
8. `r1_phone_clock.jpg`, `r1_phone_alert.jpg`, `r1_phone_timeup.jpg`.
Then a written critique (what looks cheap, crowded, low-contrast), fixes, and round 2 of the same shots.
