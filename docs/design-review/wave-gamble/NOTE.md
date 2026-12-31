# Wave gamble: review notes (Studio, 2026-12-31)

**2026-12-31: the coin flip below is gone.** The user: "wait no that was neber the gamble. it was always, u jump ahead 5
levels, and if u lose then u go back 10." You now fight the wave you jump to (`PLAN.md`). `fight.jpg` is a drawing of the new
chip and wave card, not a screenshot; the pictures and checks below show the coin version of 2026-12-19 and stay as history.

FIXES line (2026-12-19): "allow them to gamble levels foward. they can jump forward 5 levels, but if they lose they go
back ten levels. and there's a 5 minute cooldown on the gamble". D37 in CLAUDE.md, the plan in `PLAN.md`, the checks in
TESTING "Wave gamble". Checked in the brief's Part 20b (`../day-2026-12-17/STUDIO.md`).

## The rules, checked in Studio (TESTING steps 1 to 12)
- **Step 1:** the chip sits under the wave card in a break ("GAMBLE +5 50/50 −10"). The "−" draws as a real minus, not
  a box. The hover tip's text is right.
- **Step 2:** the first tap turns it gold ("CLICK AGAIN TO FLIP", "50/50: +5 waves or −10 waves"). It goes back after 4 s.
- **Step 3:** a forced win. While the coin spins, the wave card keeps WAVE 12 and START WAVE 13, then counts to 17 and
  START WAVE 18. Output: `[WaveGamble] p1 won the flip (forced by the admin TOOLS): wave 97 -> 99 (the next wave
  is 100), ready again in 300s` (and the same for 12 → 17).
- **Step 4:** afterwards the chip is grey with a countdown ("3:17"), and a tap only shakes it.
- **Step 5:** a forced loss. Output: `[WaveGamble] p1 lost the flip (forced by the admin TOOLS): wave 20 -> 10
  (the next wave is 11), ready again in 300s`. Round 1 found four leaks here (below), now fixed.
- **Step 7:** hidden in the break after wave 9, during a wave, and in a fresh run at wave 10. The break after wave 97
  says "+2".
- **Step 8:** the wave-20 augment pick shows; after a loss to 10, the replayed wave 20 offers none, and wave 30 offers one.
- **Step 9:** at wave 29 the run has 4 turret and 4 structure slots. After a loss to 19 it still has 4 and 4 (peak 29).
- **Step 10:** the checkpoint was saved at 25. A loss 25 → 15 moved it: the PLAY menu reads "CONTINUE · 15", and CONTINUE
  opens the break after 15 with peak 25 and 4 turret slots. A win 23 → 28 saves "CONTINUE · 28".
- **Step 11:** a win 97 → 99 gives wave 100 its 2:30 clock (`../wave-clock/wave100-2m30-after-gamble-win-desktop.jpg`).
- **Step 12:** the play log's `gamble` column has "+2" on the wave-100 row and "-10" on the replayed wave-20 row.
- **Not tested here:**
  - step 6 (the cooldown kept over a rejoin) needs real saves; `GambleReadyAt` is in the profile;
  - co-op (two clients), the last 2.5 s of an AUTO WAVE countdown, and a phone with a menu open.

## Round 1 (desktop): what gave the result away
Frames: `r1-win-frames-desktop.jpg`, `r1-lose-frames-desktop-red-flash.jpg`, `r1-lose-stale-text-frame.jpg`; clips
`flip-win-desktop.mp4`, `flip-lose-desktop.mp4` (old code). Shots `r1-ready-desktop.jpg`, `r1-hover-tip-desktop.jpg`,
`r1-armed-desktop.jpg`, `r1-cooldown-desktop.jpg`.

1. **The health bar told the result.** Your max health grows with the wave, and the server moves the wave the moment
   it decides. So while the coin was still spinning the bar already read the new wave's health (148 → 115 on a loss).
2. **A red flash at the answer.** The screen edge flashed red as the server answered a loss, before the coin landed.
   Logging showed the game's own red edge (`FxVignette`) never changed. It was Roblox's own health overlay, which
   flashes red whenever health drops, also when the server lowers max health.
3. **One stale frame.** After a win through the chip, the next loss showed "+5 WAVES" on the red result chip for one
   frame. Roblox draws a label whose text changes in the frame it is shown with its old text.
4. **The hover tip covered the armed chip** on desktop: it stayed up after the first click.

The layout itself held up: the chip lines up with the card, START stays the loudest thing, and colour means one thing
each (green forward, red back, gold "are you sure?", grey waiting).

## Fixes (commits 48244d8, 36c47cc)
- `HUDController`: while the coin is up (`WaveShown` set), the health bar keeps the numbers it had at the toss, for at
  most 6 s, until the card shows the new wave.
- `PolishFxController`: a drop in health that comes with a lower max health doesn't count as a hit. Roblox's own health
  overlay is off (`SetCoreGuiEnabled(Health, false)`). The game has its own health bar and red edge, and Roblox's
  overlay doubled every hit. Photo mode saves and restores the core gui states, so it stays off.
- `WaveGambleController`: the result text is set while the result chip is still hidden, and the first tap closes the
  hover tip.

## Round 2: checked again
`r2-lose-frames-health-held.jpg` (desktop, after the fixes): the bar holds 167/167 until WAVE 12 shows, there is no red
tint at the answer, the first frame of the result chip reads "−10 WAVES", and no tip covers the chip.

## Phone (iPhone 17 Pro in the device simulator)
- **Landscape** (`phone-landscape-ready.jpg`, `-armed.jpg`, `-flipping.jpg`, `-cooldown.jpg`,
  `-lose-chip-frames.jpg`): the chip sits under the card at the card's width, the coin, stakes and countdown read, and
  the result chip fills the width in red with "−10 WAVES". "50/50" between the stakes is small at this size. It is the
  chip's quiet middle, and the stakes on either side are what matter, so it stays.
  - The white box round the chip in two shots is the gamepad selection I used to press it (clicks don't reach the game
    in the simulator), not part of the chip. So the armed text reads "CLICK AGAIN TO FLIP": the simulator reported
    keyboard and mouse. A finger gets "TAP AGAIN TO FLIP".
  - The wave card in the loss frames is empty because Studio's 3D view and part of the HUD weren't drawing during that
    recording. The chip itself drew in every frame.
- **Portrait** (`phone-portrait-top-hud-crowded.jpg`; the place allows portrait, `ScreenOrientation` Sensor): the top
  row doesn't fit 402 px. The Claim pill and the First Round Buff counter lie over the wave card, START and the chip.
  This is the HUD's top row (Claim, the buff counter, the offer), older than the gamble; it is reported to the user,
  not changed here.
