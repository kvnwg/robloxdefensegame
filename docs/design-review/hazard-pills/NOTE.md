# Hazard pills (2026-12-19)

The ask: "idk what the hazard status pills are, whatever u recc", the answer to "keep the hazard status pills, or hide
them until the tutorial?". The pill under the wave card shows while a world hazard hurts you. It used to explain what
to do ("Scorching sun! Find shade or a room", "Frost 19%  Get inside a room", "Poison fog! Take shelter").

**What I recommended and built:** keep the pill, because it tells you why your health is dropping, but drop the
instructions, as the no-pop-ups rule (D34) does for everything that explains. Each pill is a short status with its icon:

- **HEAT** (Desert sun): orange.
- **FROST n%** (Snow): a dark navy pill that fills with ice colour as the frost builds.
- **POISON** (Swamp fog): green.

How to get out of a hazard goes into the tutorial.

- **Where it sits:** `HUD.TopStack`, LayoutOrder 5, right under the wave card, like the twist tag.
- **Motion:** it pops in with a small swing. Heat and Poison breathe while they hurt; Frost shows its build-up in the
  fill instead.
- **Code:** `Controllers.WeatherController` (the pill), tuning in `Data.UI.Hud.Hazard`.

All checks were done in Studio, in solo runs of each world at wave 0 during the break, where the hazards already hurt.
Swamp's fog was forced on from the server (`RunState` Weather "PoisonFog"). Phone captures use the device simulator
(iPhone 17 Pro, 750 × 381).

## Round 1 (`round1.jpg`)
- **Reads:** all three read at a glance on desktop and phone. The bevelled pill and black outline match the wave card
  above it. On phones it sits right of the Upgrade tile, clear of it.
- **Weak, the icons:** each icon blends into its own pill colour. The sun is yellow on orange. The snowflake is light
  blue on the ice fill once the frost passes about 10%.
- **Weak, Swamp:** the green pill on the green fog stands out only by its outline.

## Round 2 (`round2.jpg`, `desert-desktop-r2.jpg`, `snow-phone-r2.jpg`)
- **Fix:** each icon now sits on a dark disc (`Hazard.Disc` 20 px, 45% see-through, icon 17 px).
- **Result:** the sun, the snowflake and the poison drop stand out on every pill, including FROST over its fill (30%
  and 44% in the captures).
- **Swamp:** with its dark disc the POISON pill now reads as a chip, not as part of the fog.
- **Left as is:** the pill is 26 px tall with 14 px text, smaller than the wave card on purpose: it is a status, not
  a call to action.

## Shelter and blizzard
- **Shelter:** `desert-shade-no-pill.jpg` shows that under a Desert shade pavilion (Sheltered) there is no pill.
  Back in the sun, HEAT pops in again.
- **Blizzard:** `snow-blizzard-desktop.jpg` shows Snow in a forced blizzard: FROST climbed to 47% in 4 s. The pill reads
  over the whiteout.
