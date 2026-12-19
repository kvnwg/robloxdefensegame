# No pop-up notifications (Studio check, 2026-12-18, PC)

FIXES line (2026-12-18): "no more notifications taht pop up. we'll do all that stuff when we make thje tutorial so
they understand". D34 in CLAUDE.md, TESTING "No pop-up notifications". Part 15 check 2 in
`../day-2026-12-17/BRIEF.md`.

## What changed
- **No toasts:** `Data.UI.Toasts.Enabled = false`. `NotifyController.Toast` drops every toast unless it is sent with
  `opts.Force`, and writes "[Toasts] held back (no pop-ups) toast: ..." to the Output instead.
- **No explaining banners:** `Data.UI.Banners = false` (weather, night and day, second wind, revived). Each is written
  as "[Toasts] held back (no pop-ups) banner: ...".
- **Other players' big pulls** are a gold line in the chat (`ChatPulls`).
- **Kept** (game moments, not notifications): the WAVE banner, the boss name card, the rare-pull cutscenes, the potion
  flash, the KEEP ROLLING tag, the texts in the roll slot and the MAN TURRET card. The sounds that went with the toasts
  still play.

## Held back in this session's runs
Every one of these was written to the Output and none showed on screen:
- **Toasts:**
  - "Boss bounty! +N Coins on the ground"
  - "Rebirth unlocked! Upgrade > Rebirth, in the lobby"
  - "Your Prism Lancer was destroyed! It is gone for good." (also Hornet Swarm Hive, Longshot Railgun, Thunder Totem)
  - "Bag full: the weakest item is deleted. Place or sell items to make room."
  - "Not enough inventory space"
  - "Checkpoint saved at wave N"
  - "World N: Desert unlocked!" (also Snow, Swamp, Volcano), "World cleared! Desert unlocked", "World clear bonus! +N
    Coins"
  - "Picked up <turret>"
  - "Best turrets ready: drag one onto the map!"
  - "Your N free rolls come first" (a START press while the free rolls hold the first wave; the strip now shakes no
    instead, 8e21595)
- **Banners:** "Weather Sandstorm", "Weather PoisonFog", "Night (night)" and "Night (day)".

## Captures
| File | What shows |
|---|---|
| `boss-wave-10-live-desktop.jpg` | Grasslands wave 10, the Tusk Matriarch fight, the camera low behind a turret: the boss bar at 8.95K / 29.7K, gold and debris. No toast. |
| `boss-wave-10-just-killed-desktop.jpg` | Right after the boss died: "WAVE 11 IN 2s", the Collect All icon, gold on the plaza. No "Boss bounty!" card. |
| `boss-wave-10-live-phone.jpg` | The same wave on the phone: the wave card, boss bar and roll slot only. |
| `desert-sandstorm-desktop.jpg` | Desert wave 14 during a sandstorm (RunState Weather = Sandstorm): the orange haze over the arena, no SANDSTORM banner. |
| `desert-sandstorm-phone.jpg` | The same on the phone, wave 4: haze, no banner. |

The screen stays clear in all of them.

## Open question for the user
The hazard status pills under the wave card still show: "Scorching sun! Find shade or a room" in Desert
(`desert-sandstorm-*.jpg`) and "Frost 19% Get inside a room" in Snow (`../monster-variety/studio/act83-snow-desktop.jpg`).
They are status (they stay while the hazard lasts, and Frost counts up), not pop-ups, so they were kept. But they
explain, as the tutorial would. Keep them, or hide them until the tutorial?
