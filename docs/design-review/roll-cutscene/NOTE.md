# Rare-pull cutscenes: SURGE and CATACLYSM (review, 2026-12-15)

Built from `BRIEF.md` (plan in `PLAN.md`). Code: `Controllers/PullCutscene` (the director), `Controllers/PullWorldFx`
(the light column, ground rings, the giant item, frozen-monster outlines), `Util/PullMoment` (which cutscene and its
timings, shared by server and client), `RollService` (shield, freeze, knockback, the column for other players),
`Data.RollPresentation` `Surge` / `Cataclysm` (every number).

## What plays

| Odds for you | Cutscene | Length |
|---|---|---|
| 1 in 1K to 1 in 9,999 | SURGE: the Jam, the Lift, the Climb (4 beats), the Held Breath, the Break, the Showcase, the Return | 4.6 s |
| 1 in 10K or rarer | CATACLYSM: starts like a SURGE, then the Fracture, the Blackout, the Ritual (world camera, column, ground rings), the Implosion, the Shatter, the Coronation (giant item in the world), the Return | 9.3 s at 1 in 10K, longer for rarer |

## Screenshots (desktop 1450 × 772 unless named phone)

| File | Beat |
|---|---|
| `01_surge_jam` | the lie: the ticker stops dead on a Common |
| `02_surge_lift` | the card lifts to the centre, HUD gone, letterbox in |
| `03_surge_climb_beat4` | the orb on its 4th beat: bigger, glowing, sparks streaming in, the world darker |
| `04_surge_held_breath` | the world almost black, the orb squeezed white-hot inside contracting rings |
| `05_surge_break` | the orb bursts: shockwave ring, rays, shards and sparks fly out |
| `06_surge_showcase` | the item card: ribbon, model, name, tier, trait, the odds stamp |
| `07_surge_return_star` | the star flies into the bag button while the HUD comes back |
| `08_cata_fracture` | the orb cracks (jagged, from an impact point) and the screen cracks with it |
| `09_cata_ritual` | the world camera: column, ground rings, the counter on a dark pill |
| `10_cata_implosion` | everything sucked into one white point |
| `11_cata_shatter_frame1`, `12_cata_shatter` | the dark screen breaks into glass and flies off, the world in full colour |
| `13_cata_coronation` | the giant item at the column's foot, the name on a dark band, confetti |
| `14_cata_return` | the camera glides home, the column stays thin and faint |
| `15_infinite_break_tear`, `16_infinite_showcase` | an Infinite pull: the tear opens into a void with a rainbow rim |
| `phone_01..03` | iPhone 17 Pro size (874 × 401) |
| `before_*` | what round 2/3 fixed (see below) |

## Critique and fixes

Round 1 (all beats screenshotted at desktop):
- The orb didn't grow or charge during the Climb. **Fixed:** it grows and its glow swells each beat, sparks stream in faster each beat, the world darkens a step per beat (`03`).
- The Break's tint flash covered the shards in a flat blue wash. **Fixed:** the tint flash sits under the shards and rings; rays at 74% transparency, the world dimmed to 62% behind the Showcase (`05`, `06`).
- The return star read as an X. **Fixed:** a four-point twinkle (bold +, faint x) with a white core.
- The orb's cracks were spokes. **Fixed:** jagged polylines from an impact point, kept inside the ball (`08`).
- The ritual: screen cracks too strong, desaturated, dashed dull rings, the counter on top of the orb. **Fixed:** cracks fade to 60%, saturation kept, 36 finer ring segments drawn solid, the orb shrinks for the ritual and the counter sits under it on a dark pill so it reads over the column (`09`, before: `before_ritual_dashed_rings_no_pill`).
- The Shatter was flat blue cards under a wash. **Fixed:** every pane is split into two shards along a random cut (a hard step in a UIGradient), so they tile the screen on the first frame and fly apart as irregular glass (`11`, `12`, before: `before_shatter_flat_cards`).
- The Coronation's column was thick behind the giant and the lower text fought the model. **Fixed:** the column thins to a thread, and a dark band sits under the text (`13`).
- The roller's own column stayed thick and white in front of their camera after the Return. **Fixed:** it thins and fades before it lingers (`14`). Other players still see it thick, as a marker of where the pull happened.

Round 2/3 (found while re-checking):
- The Break's shards never showed: the timeline capped each step at 0.1 s, so at 15 fps it ran slower than its tweens. **Fixed:** the timeline keeps real time (`05`).
- A tween waiting on a delay ran on through a screenshot hold. **Fixed:** holds pause delayed tweens too (Studio only).
- Phone: the dim and letterbox stopped 62 px short of the sides (the gui keeps out of the notch). **Fixed:** the scene reaches the real screen edges, measured with a no-insets probe gui (`phone_01`, before: `before_phone_safe_area_gaps`).
- Phone: the thumbstick, jump and sprint buttons stayed up during the CATACLYSM, when they do nothing. **Fixed:** they go with the HUD and come back with movement at the Return (`phone_03`, before: `before_phone_touch_controls_on`).
- The choir (7 s) sang on after the SURGE was over. **Fixed:** it fades out with the Return (`AudioController.FadeSound`); measured volume 0.75 when the HUD comes back, 0 a second later.

## Edge checks (brief §10.4), all in Studio playtests

| Check | Result |
|---|---|
| Tap to skip a SURGE (from 1.0 s) | skip at 1.2 s: straight to the Break, HUD back at 2.1 s (4.6 s without a skip) |
| Tap to skip a CATACLYSM (from the Shatter) | skip at 7.0 s: HUD back at once, camera home 0.65 s later |
| Skip Reveals "1 in 10K" | a 1 in 1K pull shows no cutscene (and no shield); a 1 in 10K pull still plays the CATACLYSM |
| Monsters near you | 60 monsters around the player: frozen from the Blackout, thrown from 20 to 45 studs at the Shatter, stunned, then walking back in |
| Can't be hurt | health stayed 100 through the whole CATACLYSM with 60 monsters on the player; hits resumed when the shield ended |
| Death mid-ritual | killed from the server during the ritual: camera back on the player, FOV, colour, HUD, guis, controls and world effects all restored |
| Infinite tier | the tear and the rainbow void play (`15`, `16`) |
| Output | no errors in any of the runs |

## Not checked here
- **Sound by ear:** every sound loads and plays (logged), but whether it sounds right is the user's call.
- **Two players:** other players see your column through the `PullPillar` announce. That needs two clients (a Studio local server with 2 players), not run here.
- **Test tool note:** the MCP `execute_luau` resets the play camera to Custom when a call returns while it is Scriptable (Output says so), so ritual tests must keep the call running or watch from one long call. Players never hit this.
- **DEBUG buttons** "Pull 1K / 10K / 1M / 1B" were added to `StarterGui.DebugPanel` in Studio only: save the place (File > Save to File) to keep them.

## Counter climbs to the item's own odds (Studio check 2026-12-17, PC)

The build-up's counter now climbs to the item's odds at no Luck. This was the FIXES line "never put the luck adjusted
rate when ur rolling". Checked with Luck x1M (DEBUG `LuckBoost`) and forced pulls, the cutscene paused at each beat
with `CutsceneHoldAt`.
- **SURGE:** Thunderforge Railgun, 1 in 2.5B, which shows as "1 in 3B" because odds are whole numbers.
  - The last beat reads "1 in 2B+" (`counter-surge-lastbeat-desktop.jpg`): the round number at or below the odds.
  - The stamp reads "1 in 3B" (`counter-surge-stamp-desktop.jpg`), the same as the item's Index tile.
- **CATACLYSM:** Sky Citadel, 1 in 550B.
  - The last beat's scramble reads "1 in 59B+" (`counter-cataclysm-lastbeat-desktop.jpg`). It moves between the beat's
    50B and 100B, never above the item.
  - After the fracture roll, the counter in its pill reads "1 in 500B+" (`counter-cataclysm-pill-desktop.jpg`).
  - The stamp reads "1 in 550B" (`counter-cataclysm-stamp-desktop.jpg`).
- **Phone** (iPhone 17 Pro, landscape):
  - A CATACLYSM of Starbinder Arbalest (1 in 3T) shows "1 in 2T+" in a 97 × 27 pill round 80 × 24 text, and the
    stamp reads "1 in 3T" (`counter-cataclysm-pill-phone.jpg`, `counter-cataclysm-stamp-phone.jpg`).
  - The pill is sized from the text's bounds when the ritual starts. By then the roll has finished, so longer texts
    fit as well: on desktop, "1 in 500B+" measured 210 × 46 in a 242 × 52 pill.
- **Fixed on the way:** a PHOTO button from an earlier Legendary+ pull sat on top of the next cutscene, because PhotoUI
  stays on during cutscenes for photo mode. `PhotoModeController` now hides it when `CutsceneUp` turns on. Checked on
  the phone: the button showed, a second pull hid it for the cutscene
  (`counter-surge-lastbeat-phone-no-photo-button.jpg`), and that pull offered its own button 1.9 s after it ended.
- **Output:** clean on client and server.
