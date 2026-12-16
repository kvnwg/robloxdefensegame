# HUD restyle: review note (2026-12-16)

Ask (2026-12-15): "look at the way the hud is designed here. use that same design with the way the header looks and the
font, icons too, use that kind of style". The study of the reference and the plan are in `PLAN.md`. We take its style
only: none of its art, icons, names or text, and no frames of it are in the repo.

All shots: desktop 1450 x 772, phone = Studio's iPhone 17 Pro (750 x 381). `r1_` / `r2_` / `r3_` files show what a round
found; `final_` files show the result; `closeup_` files are 2x crops.

## Round 1 (PLAN.md steps 1-5)
Built the studs pattern for every header, row, tile and card (`Theme.Pattern`), the header banner that overhangs the window
with its own near-black outline (`Theme.Header` Overhang, Outline), Title Case titles with a near-black stroke, one heavy
font (`Fonts.Body` ExtraBold), outlined icons (`Theme.IconOutline`) and grey idle tabs (`Theme.Tab`).
Shots: `r1_desktop_daily`, `r1_desktop_index`, `r1_desktop_quests`, `r1_desktop_lobby`, `r1_desktop_run`.

## Round 2 critique (of the round-1 shots)
Headers already read like the reference. What still didn't:
1. **Big buttons were flat.** The reference's big call-to-action button carries the header studs, larger. Ours (PLAY,
   PLAY SOLO, START WAVE, EQUIP BEST) were plain gloss.
2. **The red X melted into red and orange headers:** its outline was dark red (Daily, Run Shop).
3. **Tab icons sat inside their pills;** the reference's tab icons are bigger and hang over the pill's left end.
4. **The Index tabs and filters were dark boxes,** not the idle-grey / bright-active tabs every other menu uses, and its
   tiles were all one charcoal. The reference colours each index tile by its rarity.
5. **Rail tiles read small on desktop** (60 px).

### Fixes
1. `UIKit.studs(button)` and `UIKit.button{ Studs = true }`: a larger stud layer (`Theme.Button.Studs`, cell 18,
   transparency 0.9). A button that draws its own text (START WAVE) gets a `Caption` label above the studs that follows its
   Text, colour, font and stroke; buttons with child labels (PLAY, PLAY SOLO, EQUIP BEST) keep them on top.
   `closeup_play_studs`, `closeup_start_wave`, `closeup_equip_best`, `closeup_play_solo`.
2. `Theme.Close.Stroke` near-black. The Daily window builds its own X, so `Daily.CloseStroke` too (the first try missed it:
   `r2_desktop_daily_x_still_red`, `closeup_daily_x_before` / `_after`).
3. Tabs set `IconBreakout` (`Theme.Tab.IconBreakout` 1.2 x the pill height). The icon hangs `IconOverhang` (0.12) of its
   width past the pill's left end. A first try at 0.3 covered the tab before it (`r2_desktop_quests_overhang_too_big`).
4. Index tabs use `Theme.Tab` (idle grey, active in the mutation's colour, `Index.TabActive` for None and Shadow); the
   filters likewise (Turrets orange, Structures blue). Each tile is a stage in its tier colour like the bag cards
   (`Index.TileStage`, `Bag.StageTint`), darker while you haven't rolled it: grey Commons, green Uncommons, blue Rares,
   purple Epics (`final_desktop_index`, `final_desktop_index_rare`).
5. `Hud.Tiles.Size` 66.

## Round 3 critique (phone)
1. **The Index's mutation tabs covered the left rail** (Shop, Rebirth, Upgrade, Boosts) on the phone
   (`r2_phone_index_covers_rail`). Fix: on touch the rail and the Coins block slide off the left edge while a menu is
   open and come back when it closes (`ProgressMenuController` placeRail, `Hud.Tiles` AwaySeconds 0.14 / BackSeconds
   0.22). Desktop menus clear the rail, so it stays there. Checked: desktop stays at x 8 with a menu open; phone goes
   to x -195 and back to x 8.
2. **The Settings header covered the START WAVE row,** with "STA" peeking out at its left (`r3_phone_settings_covers_start_wave`).
   Fix: on touch the START WAVE / AUTO WAVE row steps aside while a menu is open (`HUDController` refreshWaveCtl); the
   wave card with your health stays.

## Final
Desktop: `final_desktop_lobby`, `final_desktop_run`, `final_desktop_play_menu`, `final_desktop_run_shop`,
`final_desktop_index`, `final_desktop_index_rare`, `final_desktop_turrets`, `final_desktop_settings`,
`final_desktop_daily`, `final_desktop_quests`.
Phone: `final_phone_lobby`, `final_phone_run`, `final_phone_run_shop`, `final_phone_index`, `final_phone_turrets`,
`final_phone_settings`, `final_phone_quests`.
No errors in Output in any of the playtests.

## Left as is
- **Slider thumbs** (Settings) stay plain white: the reference shows no slider.
- **The Upgrades hex screen** keeps its full-screen layout with a Close button at the bottom (an earlier user decision,
  the reference-pass hex format), not a banner window.
- **Positions and layout** of the rail, roll bar, wave card and top pills (D15, D16), and the colours per menu.
