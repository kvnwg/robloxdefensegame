# Admin MONSTERS tab (Studio check, 2026-12-18, PC)

FIXES line (2026-12-18): "i should get a slider for monster damage and health, whatever i set it to should be the new
strenght for that round in admin. i';ll prompt the terminal when i want it to be applied and saved." D32 in CLAUDE.md,
TESTING "Admin MONSTERS tab". Code: `Controllers.AdminController` (buildMonsters), `EnemyService:SetAdminMults`,
`Data.Admin.MonsterStrength`.

## What the tab shows
- A status line under the tabs: "Monsters: health x0.5 • damage x1 in Grasslands, wave 2" (in the lobby without the
  world and wave).
- A "Monster strength" card: HEALTH and DAMAGE sliders (dark track, a notch at x1, a white knob, a value box on the
  right), a row of chips under each (x0.5, x1, x2, x3, x5, x10), and a red RESET TO x1.
- The slider fill runs from the x1 notch to the knob: teal below x1, gold above. The value box text takes the same
  colour.
- A "Try it" card under it.

## Measured (Desert, wave 40; `../day-2026-12-17/STUDIO.md` Part 17 item 1)
- **HEALTH x5:** the monsters alive were rescaled at once and kept their share of health. A Dune Scuttler went from
  1.77M to 8.85M, exactly x5.000, and back on x1. New spawns matched them.
- **Output:** `[Admin] Monster strength: health x5, damage x1 (was x1, x1) in Desert wave 40, 175 monsters alive`.
  Set in a break, the line says "... in Desert, the break after wave 40, 0 monsters alive".
- **The ADMIN pill's tag** read "HP x5", then "HP x5  DMG x2".
- **Play log:** wave 41, played at HEALTH x5 and DAMAGE x2, ended its row in `5.00,2.00,5.00,2.00,0.00`: `m_hp`,
  `m_dmg` at its start, `m_hp_end`, `m_dmg_end` at its end, then the `night` column (always 0.00 in Desert).
- **DAMAGE x0.5** (Grasslands, the break after wave 76, a "Tank monster" BoulderBrute held at HEALTH x50 so it
  lived): its hits on a Prism Lancer were 3,468.2 each at x1 (5 hits) and 1,734.1 each at x0.5 (5 hits); on the player
  45.875 each at x1 (6 hits) and 22.938 each at x0.5 (9 hits). Exactly half both ways. Each change printed its Output
  line (`... damage x0.5 (was x50, x1) ... 1 monsters alive`).
  - The player hits were read with the character's MaxHealth at 1,000,000. At god mode's 1e9 a hit of 23 is lost to
    the rounding of `Humanoid.Health` (a 32-bit float), so x0.5 looked like no hits at all. Not a game fault.
- **RESET TO x1** gave "Monsters: health x1, damage x1", and the run state's `AdminMonsterHealth` and
  `AdminMonsterDamage` read 1.

## Round 1 (desktop, HEALTH x0.5)
`monsters-tab-x0.5-desktop-r1.jpg` (Grasslands, wave 2).
- **Cheap:** the card's text was a five-line wall of small text: what it multiplies, that it is for the whole server,
  that nothing is saved, the Output and the play log, and the terminal. The design bar bans walls of small text.
- **Wrong:** every chip was grey whatever the value, so the chip rows never showed which value was in force. Only the
  value box did.
- **Good:** the teal fill and the teal "x0.5" read as "weaker" at a glance. The status line names the world and the
  wave.

## Changes (0079087, `AdminController`)
- The card text is two lines: "Every monster's health and hits, bosses and elites too, from the ones alive now on.
  Whole server, until you change it; not saved. Each change goes to the Output and the play log."
- The chip of the value in force lights up in the slider's colours: gold above x1, teal below, blue at x1. A typed
  value between the chips (x7.5) lights none.

## Round 2 (desktop, HEALTH x2)
`monsters-tab-x2-desktop-r2.jpg` (Grasslands, the first wave held by the free rolls).
- The HEALTH x2 chip is gold and DAMAGE's x1 chip is blue: the value in force reads from the chips, in the same colour
  as the fill.
- With the shorter text the "Try it" card starts inside the first view.
- **Seen, not changed:** the status line says "wave 1" while the wave card reads WAVE 0 (the first wave hasn't started;
  13 free rolls are left).

## Phone (Device emulator, landscape, lobby)
- `monsters-tab-x1-phone.jpg`: x1, the x1 chip blue. The two-line text stays two lines.
- `monsters-tab-x5-phone.jpg`: HEALTH x5, the gold fill and the gold x5 chip. The status line shows in green:
  "Monsters: health x5, damage x1".
- `admin-pill-hp-tag-phone.jpg`: a gold "HP x5" tag with dark text, centred under the ADMIN pill on the lobby rail. It
  reads at phone size.
- **Critique:** on a phone the window shows one slider at a time. The title bar, the six tabs and the status line take
  the top 40% of it. At x1 the HEALTH chips are cut by the bottom edge, and DAMAGE and RESET TO x1 need a scroll.
  Left as is in this round.

## Desktop at x1 and x5 (Grasslands, the break after wave 76)
- `monsters-tab-x1-desktop.jpg`: both x1 chips blue, both knobs on the notch, the status line "Monsters: health x1 •
  damage x1 in Grasslands, wave 77", RESET TO x1 grey.
- `monsters-tab-x5-desktop.jpg`: HEALTH x5: the gold fill from the notch to the knob, a gold "x5" in the value box, the
  x5 chip gold, the status line green ("Monsters: health x5, damage x1"), RESET TO x1 red. DAMAGE stays at x1 in blue.
- The DAMAGE label caught the panel's passing label shine in this frame (gold over "MAG"); it is the panel's shine
  sweep (`LabelShine`), not a colour of its own.
- The "Try it" card is cut by the window's bottom edge and needs a scroll, as on the phone. Left as is.
