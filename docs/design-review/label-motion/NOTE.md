# Label motion (2026-12-16)

User asks: "i need every labela dn everything to have a slight animation like the videos i sent u" and "when u click
play to select the worlds, the words should be animated".

## The references
- The HUD recording (Drive 1IP1ilsPnD5osr5_7K6KiUHJkVXThv-Xn) played only as stills in the browser (a Pet Index and a
  trading screen), so it gave no motion timings.
- From the shop recording studied for the shop rebuild (`docs/design-review/shop-restyle/`): text stays still and readable;
  the life comes from a light passing over gold words now and then, one thing at a time, never everything at once.

## What is built (`UIKit.labelFx`, tokens `Data.UI.LabelMotion`)
- A gold band (Tint rgb 255,222,110) sweeps across a label's words in 0.7 s. Labels are in groups and a group gives
  one label on screen a sweep at a time: Header every 2.6 s (window titles, PanelKit), Rail 1.6 s (left menu tile
  names), Buttons 1.9 s (UIKit.studs captions), Hud 2.2 s (the wave title), Worlds 0.85 s (PLAY menu world names, in
  the world's colour).
- PLAY menu: the world names type in one after another when the menu opens (28 ms a letter, 50 ms between cards),
  then their sub line fades in; a newly picked world's name punches; the COMING SOON tags sway.

## Round 1 (`round1-rail-labels-sheet.png`, `round1-play-menu-typing-sheet.png`)
- Rail names: the sweep shows ("Quests" frame 1, "Spin" frame 4); slight, as asked.
- PLAY menu: the typing shows in frame 1 ("OCEA", "HAU", "S").
- Missing: no HUD label had it. Added the wave title (Hud group); checked in a playtest that its sheen runs
  (caught mid-sweep, offset -0.10).

## Round 2 critique (desktop recordings of the run HUD, Daily and Shop windows; phone recording of the Daily window)
- **Most labels never moved.** Only the five groups above had the effect; tabs, counters, day cards, shop titles and
  the right column didn't. Fix: an auto picker. Every short label in PlayerGui (2-24 letters, words at least 13 px
  tall, on screen) is a candidate, and one sweep starts every 0.9 s on a random one, so there is always a glint
  somewhere and never more than one or two at once (`LabelMotion.Auto`). A full scan of 1,321 labels found 22 on
  screen; random picks out of all of them mostly missed, so the scan is spread over frames (80 a frame) and the
  turns pick from the on-screen pool.
- **Coloured words couldn't shine.** The gold band is a UIGradient on the label, which only multiplies the text
  colour. Fix: coloured words (and buttons with a background, which a gradient would tint too) get a copy of their
  words on top, see-through except in a band: white over coloured text, gold over white text (`LabelShine`, hidden
  between sweeps, not archivable so a cloned label can't carry a frozen copy). Seen: the green "X2" badge goes white
  in the band (`round2-desktop-coloured-badge-glint.png`).
- **The band was over the words for one or two frames.** It crossed the whole label box (a 449 px title box with
  197 px of words), eased. Fix: it now runs from just before the first letter to just past the last at an even
  speed, its width a share of the words (`BandOfText`, `Lead`). Before the even speed it lit "Da" and "y" of "Day 7"
  and skipped the "7" (`round2-desktop-day7-before-even-speed.png`); after, "DOUBLE ROLL" lights letter by letter
  over five frames (`round2-desktop-shop-title-glint.png`), and so do "3x Luck" and "AUTO WAVE".
- **One button shone every 1.9 s.** START WAVE was the only stud button on screen, so its group gave it every turn.
  Fix: a label shines at most once every `MinGap` (6) seconds. Re-recorded: once in 10 s.
- **Hidden labels took turns.** The roll bar slides below the screen while a menu is open, and its Luck number still
  got sweeps (y 734 in a 768 px window, under the top bar inset). Fix: on screen is measured against the ScreenGui's
  own area, and labels in a faded CanvasGroup don't count.
- **Phone** (iPhone 17 Pro, `round2-phone-daily-glint.png`): the glint reads on the 16 px day names ("Day 4", frames
  23-27) and on the "x2" counts; the left menu names are 9-12 px tall there, so their gold band is small but visible.
  Nothing moves or resizes, so nothing can clip.

## Result
Every short label on screen gets a slight gold glint now and then: window titles, menu names, tab and button text,
counters (Coins, Luck, rewards), card names and HUD captions. At most one or two at once, each label at most every
6 s. Coloured text gets a white glint instead.
