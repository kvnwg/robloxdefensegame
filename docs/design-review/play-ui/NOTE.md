# Loading screen, PLAY button, PLAY menu, start screen: review (2026-12-14)

User request: "the ui for loading in, when u click play. the start solo run image when u first load in. it all needs to be revamped, add images and icons wherever u can, add satisfying animations haptics and sounds wherever u can". Plan: `PLAN.md`. Before: `r0_*`.

## Loading screen (`ReplicatedFirst.LoadingScreen`, tuning `Data.UI.Loading`)
**Before** (`r0_loading_old.jpg`): navy/purple fade, a purple die and a thin bar. It had the generic AI look the quality bar bans.

**Now** (`final_loading_desktop.jpg`, `final_loading_phone.jpg`):
- **Backdrop:** a painted Grasslands vista with a sky gradient, a sun with soft rings, drifting clouds, three layers of rolling hills that sway, little trees and rising sparkles.
- **Logo:** a chunky two-line gold logo, "ROLL A / DEFENSE", with a dark extrusion. A white die tumbles on its corner and lands on a six.
- **Ribbon:** a red "ROLL · BUILD · DEFEND" ribbon.
- **Turrets:** three real turrets stand on the hill, rendered live in a ViewportFrame and turning slowly: Pebble Shooter, Tempest Choir and Aurora Ice Spire, with the biggest in the middle.
- **Bar and tips:** a glossy gold progress bar with sliding stripes and a TIP pill.
- **Exit:** the logo punches out with a whoosh and a haptic tick, then everything fades.

Rounds:
1. `r1_loading.jpg`: the turrets sat half under the bottom of the frame. The hitbox is smaller than the art, and models with a PrimaryPart ignore `WorldPivot`. The translucent shadow discs drew over the models, because translucent parts sort badly in ViewportFrames. HawkEye and DawnChoir read as flat shapes.
2. `r2_loading.jpg`: picked three tall, colourful silhouettes from a 16-turret contact sheet. Still cut off.
3. `r3_loading.jpg`: placed by the bounds of the visible parts with opaque shadows, so they stand on the hill. They were too tall: the middle one hid behind the ribbon.
4. Final: the turret band fits between the ribbon and the bar.
   - Phone (`r1_loading_phone.jpg`): the "Ready!" line ran under the TIP pill, and the notch safe area left the lobby showing at the sides. The bar now stacks above the tip in pixels, and the gui uses `ScreenInsets = None`.

## PLAY button (`PlayMenuController`, `Data.UI.Hud.PlayMenu.Button`)
**Before** (`r0_lobby_play_button_old.jpg`): a flat gold slab with dark text.

**Now** (`final_play_button.jpg`):
- A glossy green block that breathes.
- A fire-sword icon breaks out of its left end and rocks gently.
- A white label stroked in the button's dark shade, and a shine sweep.
- A haptic tick on press. It turns teal and reads "PARTY n/m" while you are in a party.

## PLAY menu
**Before** (`r0_play_menu_old.jpg`): text-only tiles with a colour strip, chest locks over the numbers, and an empty bottom half.

**Now**
- **World cards** (`final_play_menu_desktop.jpg`):
  - Each card shows its world's lobby portal art (`LobbyPortals.DrawArt`), cropped to a band around the horizon in a rounded CanvasGroup, with a shade at the bottom.
  - Each card has a number badge in the world's colour, the name and a status line: Easy / Saved at wave N / Cleared in green / Clear world N in red.
  - Locked worlds are greyed, with a small lock chest in the corner. Tapping one plays the error buzz and a haptic bump, and the card wiggles.
  - The picked card gets a gold outline and a gold check that pops in. Picking plays a soft pop pitched up per world, with a haptic tick.
  - The cards scale in, staggered, when the menu opens, with a sweep sound.
- **Bottom row:**
  - A NEW RUN / CONTINUE · N switch.
  - A big green PLAY SOLO that names the picked world, with the sword breaking out.
  - PLAY SOLO plays a whoosh and a power-up and gives a haptic thump.
- **WITH OTHERS** (`final_with_others.jpg`): the cards get shorter, so OPEN PARTIES and CREATE PARTY fit under them. "Shared Coins, the same start for everyone" moved into the subtitle.
- **Phone** (`final_play_menu_phone.jpg`): compact mode below 420 px of window height or 460 px of screen height. There is no subtitle, the tabs and buttons are slimmer, and the cards form one row you swipe sideways, with the next card peeking in.
- The menu is now drawn above the left rail (`PartyUI` DisplayOrder 24, like the other menus).

Rounds:
1. `r1_play_menu.jpg`:
   - The cards were short, with empty space under the buttons.
   - The pictures were mostly dark silhouettes.
   - The big centre chests covered the art.
   - The check mark was a bent arrow.
2. `r2_play_menu.jpg`:
   - Horizon lower (0.7) and lighter top shade.
   - The check is built from two rounded bars that meet at the vertex.
   - The window height now fits the content.
   - WITH OTHERS (`r1_with_others.jpg`) still pushed CREATE PARTY off the bottom. The card height now follows whatever rows are showing.
3. Phone:
   - `r1_play_menu_phone.jpg`: PLAY SOLO was scrolled off screen, the left rail drew over the menu, and the locks covered the names. Added compact mode, moved the lock to the corner and raised the DisplayOrder.
   - `r2_play_menu_phone.jpg`: the row wrapped into a hidden second row. It now fills one card per column.

## Start screen (`StartScreenController`)
The old Studio-only "Start Solo Run" box with world number buttons (`r0_start_solo_old.jpg`) is retired: the PLAY menu starts every run, in Studio too.

The run server's wait for the party is now a charcoal card (`final_waiting_card.jpg`): a tumbling glossy icon, "WAITING FOR YOUR PARTY", and "n of m players are here". It is shown only on live run servers; it was forced visible for this shot.

## Known limits
- The menu's sounds and haptics could not be heard or felt in the MCP playtests. They are wired through `AudioController.Play` and `HapticController.Play`, with names that exist in `Data.Audio` / `Data.Haptics`.
- The card art is the portal art: moody by design (glowing windows in a night lobby), so the cards are darker than flat posters would be.
