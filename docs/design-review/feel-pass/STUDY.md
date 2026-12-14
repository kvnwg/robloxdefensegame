# Feel pass: study of the reference recording (2026-12-14)

Source: the user's phone recording of a popular roll game (`ScreenRecording_12-13-2026 13-32-22_1.mp4`, 112 s, 60 fps).
Crops are in `reference/`. Same rules as before: copy the feel, timing and layout, never names, characters or art.

## What the recording cannot show

- **Sound:** the audio track is digital silence from start to end (every sample is 0). At 27 s the phone's Control Centre shows silent mode on, so the game's sounds were never recorded. The sound plan below is therefore built from what happens on screen, not from listening. A new recording with the ringer on (silent switch off, volume up) would let us match the real sounds.
- **Haptics:** no screen recording captures vibration. The haptic plan below is built from the events on screen, using Roblox's `HapticEffect` (iPhone, Android, PlayStation and Xbox pads).

## Fonts (`reference/font_cash.jpg`, `reference/font_pills.jpg`)

- **One family: Montserrat at Black/ExtraBold** for everything the game draws: Cash, pill labels, tile labels, "1 in 2m" and item names. We already use Montserrat Heavy (UIKit `Fonts.Display`).
- **Strokes are tinted, not black:**
  - Cash `$1.57t` is lime green with a dark green stroke about 12% of the cap height, plus a soft drop shadow.
  - Pill labels are white with a stroke in the dark shade of the pill: brown on the gold Hub pill, navy on the blue Home pill, dark green on the green Shop pill.
  - Item names are white with a black stroke.
- **The "Claim" pill and the gear copy Roblox's own top bar.** They use a dark translucent pill with Roblox's system font, so they read as part of the platform and stay calm.
- **Numbers are the biggest text on screen.** The small "Friend Boost +0%" line sits under the Cash at about 40% of its size.

## Look of the UI

- **Saturated, glossy blocks, never dark-grey boxes:**
  - Each left tile has its own colour (rainbow Shop, red Rebirth, blue Index), with a top-light gradient, a thick dark outline and a faint checker pattern.
  - The icon is oversized and breaks out of the top edge of the tile.
  - The label sits over the bottom edge.
- **Top pills:** gold, blue and green, each with a darker bottom lip (bevel), a checker pattern, a thick outline, and an icon to the left of the label.
- **Badges:** a red circle with a white "!" (or count) and a soft red halo ring.
- **Panels:** charcoal bodies (#2b2b2b) with a full-width coloured header bar and a red square X:
  - Daily Rewards: a bright red checkered header.
  - Settings and Rebirth: a light grey header.
  - Index: a blue header.
- **Daily tiles:**
  - The tiles are near-black with a faint checker.
  - Each border is coloured by the value of its reward: blue, purple, gold for today, and a white-to-pink gradient for Day 7.
  - The reward icon fills about 60% of the tile, with a dark blurred copy behind it and small white four-point sparkles.
  - The quantity "x100" is big, white, with a black stroke.
  - Claimed days dim to about 30% and show a big green check.
  - Under the panel, "Reward Ready!" appears in lime with a dark stroke; you claim by tapping today's glowing tile.

## Motion (measured frame by frame)

- **Opening a menu** (`reference/settings_open_60fps.jpg`, `reference/daily_open_sequence.jpg`):
  - The panel appears at about 55% size, a little below its final spot, and rises as it grows.
  - It reaches 95% at 0.18 s, overshoots about 3%, and settles by 0.33 s (back-out easing).
  - The world behind it blurs fully within about 0.1 s.
  - The camera zooms in slightly, so the view tightens.
  - The top pills vanish at once, and the bottom bar (BACKPACK / ROLL / UPGRADES) slides off the bottom in about 0.12 s.
  - The left tiles, Cash, Claim pill and the roll display stay.
- **Switching menus** (Rebirth to Rebirth Stats): the old panel is gone in one frame, and the new one pops the same way.
- **Idle motion:**
  - The rainbow Shop tile's gradient slides constantly.
  - The featured offer rocks about ±6° on a roughly 2 s cycle, with white rays spinning behind it.
  - "999x luck" uses a rainbow gradient that slides along the letters and tilts with the button.
  - Nothing else moves, so the motion reads as special.
- **Feedback after an action:** Rebirth swaps the values instantly, the bar resets, the button greys out, and a green "Rebirth successful!" appears under the panel. There is no big cutscene; the panel itself carries the change.

## Daily rewards: never just Cash

The reference's week has no Cash at all:

| Day | Reward |
|---|---|
| 1 | an item stack |
| 2 | gems x100 |
| 3 | green Luck potions x3 |
| 4 | rainbow crystals x100 |
| 5 | blue Luck potion |
| 6 | 2 rerolls |
| 7 | a big pink Luck potion |

Every day is a boost or a resource you feel in the next roll. For us (user request): boosts (Luck, Super Luck, Cash, Roll Speed and Mutation potions), Trait Rerolls, extra Lucky Spins, and a **free rebirth on Day 7**.

## Sound plan (built from the events on screen)

Every action gets a sound; rarer and bigger moments sound bigger:
- Buttons: soft tick on hover, pop on press.
- Panels: whoosh-pop on open, softer close.
- Toggles: click.
- Sliders: ticking as they move.
- Claiming: a chime, then a sparkle on the reward.
- Rolls: a ticking reel, a landing thunk, a tier sting.
- Luck multiplier: a "ding" that rises in pitch with the chain.
- Coins and Cash: a ching.
- Rebirth: a rising whoosh and a choir hit.
- Errors: a soft buzz.

The current state and gaps are audited in the feel-pass NOTE.

## Haptic plan

| Event | Haptic |
|---|---|
| Button press, toggle | UIClick |
| Hover and focus (gamepad) | UIHover |
| Toasts, reward ready, quest complete | UINotification |
| Each reel step of a roll | a short custom tick |
| Landing a rare pull | GameplayCollision |
| 1-in-1M+ pull, boss spawn, rebirth | GameplayExplosion |
| Getting hit | a short custom pulse |

Settings has a Vibration toggle.
