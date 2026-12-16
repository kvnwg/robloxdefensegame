# Label motion (2026-12-16, in progress)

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

## Still to do
- Phone captures of the sheen on headers and buttons, and round 2 of the critique.
- Coloured labels (the gold Coin number, green Luck) can't show a gold band: a UIGradient only multiplies the text
  colour. They need another treatment (a white text with a coloured gradient, or a pulse) if the user wants them too.
