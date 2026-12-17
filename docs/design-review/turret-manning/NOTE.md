# Turret manning: Studio check and review (2026-12-17, PC)

The Studio check of the manning merge (D27, `BRIEF.md` here), run in the open place on the PC: desktop (1450 x 772)
and phone (iPhone 17 Pro in the Device Simulator, 750 x 381 game view). Output clean in every session: none of the
`[ManningService] aim: / check: / get off:` warnings. Test turrets: Rivet Gun (Rare Gatling), Seismic Thumper (Epic
Mortar), Meteor Hammer (Legendary Cannon), Stone Keep for the roof.

Capture note: the Studio capture doesn't draw AlwaysOnTop billboards (the MAN TURRET card and the damage numbers are
AlwaysOnTop). For `desktop-prompt.jpg` and `phone-prompt.jpg` the card was switched to AlwaysOnTop off and nudged
toward the camera for the shot only, so in those two pictures the gun or the avatar can cover part of it. In play it
draws over everything, centred on the gun.

## Checks

| # | Check | Result |
|---|---|---|
| 1 | Remotes `ManRequest`, `ManAim`, `ManShot` | All three there, Output clean. |
| 2 | MAN TURRET card with E, goes past reach | On at 4 and 7 studs from the gun's side, off at 9 and 12 (`Manning.Reach` 7), back at 4. It follows a moved turret (onto a roof). `desktop-prompt.jpg`. |
| 3 | E: first person, locked | `CameraMode` LockFirstPerson, camera 1.0 stud from the head; the mouse wheel and O don't zoom out. `Manning` = the PlacedId, `ManningRange` 35; turret `MannedBy` = the UserId, `ManPivot`, `ManSeat`; its tag hidden. Caption and the tray slot (shield 1.5x) show. `desktop-manning.jpg`. The whir and clank need your ear. |
| 4 | Firing at the crosshair | It doesn't fire by itself (my first try: 38 monsters within 30 studs and it never fired until I held the trigger). Holding click fires; the crosshair turns gold with a burst on a monster (`desktop-firing.jpg`). A Mortar aimed at the ground: the blast lands there (`desktop-mortar-ground-blast.jpg`, 18 shots in 6 s with no monster around). Aiming past the range shows OUT OF RANGE in red (`round1-desktop-mortar-outofrange.jpg`). |
| 5 | Man log | Rivet Gun (Gatling): on its own 10.00 shots/s, 44 dmg/shot; manned 14.97 shots/s, 66 dmg/shot: **x1.50 fire rate, x1.50 damage**. Seismic Thumper (Mortar) manned: 2.98 shots/s, 4,110 dmg/shot (its own rate wasn't logged in the same window). |
| 6 | E gets you off | Put down 3.9 studs from the gun's centre, unanchored, Classic camera, zoom back to 10 studs, a jump rose 7.3 studs, the card back. |
| 7 | Roof turret | Rivet Gun moved onto the Stone Keep roof (13 studs up): from the ground 3 studs off the wall the card shows and E puts you on the roof behind the gun (eye at 15 studs). B put me down on the roof beside it. `desktop-roof.jpg`. The card only shows while the gun is on screen (Roblox shows no prompt for one off screen); with the camera facing away it stays hidden. |
| 8 | Big gun | Meteor Hammer: a gunner's step under you (`ClientFx.GunnerStep`), the barrel below the crosshair, parts in front see-through. Round 1 found its tier light column in the way (below). `round2-desktop-big.jpg`. |
| 9 | Getting off by itself | B (build mode): off. Photo mode (the PHOTO button after a forced Legendary pull, tapped on the phone): off. Death: off at once, MannedBy cleared (solo death then ends the run, as designed). Break structure under a roof turret: the gun dropped to the ground, you are off. World clear (SetWave 100, boss killed while manning): off when the state went to Cleared. Man nearest with no turret: toast "Place a turret first". |
| 10 | Menus | The augment pick opened while on the gun: a Modal button (`ManningUI.FreeMouse`) frees the mouse, the crosshair is hidden, holding click for 4 s fired 0 shots, PICK worked. After the pick FreeMouse is off and you are still on the gun. `desktop-menu-augment.jpg`. |
| 11 | Break | The key row reads SPACE START WAVE; Space started wave 1 and (a run later) wave 2 from the gun. |
| 12 | Gamepad | ButtonX on, ButtonY started the wave, ButtonR2 fired (90 shots, 14.92/s), ButtonX off. Sent as key events with no pad connected, so the pad's button pictures in the key row and right-stick aiming weren't seen. |
| 13 | Co-op | **Not run:** needs Test > Local Server with 2 players. |
| 14 | Phone | The card shows a gold turret icon; a tap on it gets you on (the card takes the touch). FIRE bottom left (74 px), GET OFF where the jump button was (70 px; the jump button is hidden), holding FIRE fired 78 shots at 14.95/s, GET OFF works. The caption sits above the roll bar without touching it; the thumbstick doesn't show under FIRE. `phone-prompt.jpg`, `phone-manning.jpg`. Dragging on the screen or on FIRE to aim wasn't tried (the tool can't drag a touch). |
| 15 | Two visual rounds | Below. |

## Round 1: critique
1. **Legendary light column in the face.** On the Meteor Hammer the gun's own Legendary tier VFX (a 5-stud gold aura
   column, `ClientFx.TierVfx`) rises through the eye: from the seat it is a pale band over the whole top middle of
   the view (`round1-desktop-big.jpg`). Every Legendary+ gun has one; rarer tiers add halos, starfields and orbs.
2. **Pale slab on a Mortar.** The Seismic Thumper's hammer sits 2.6 studs in front of the eye, inside the fade cone;
   at `FadeTo` 0.75 a light metal part reads as a pale slab over the top of the view on a sunny day
   (`round1-desktop-mortar-outofrange.jpg`).
3. **Phone: your own gun's tag.** On the phone the RARE / 440 DPS tag of the gun you man showed at the top centre
   (`round1-phone-manning.jpg`); on desktop it was hidden.

## Round 1: fixes
1. `TierVfxController`: the turret you man has its tier VFX put away on your screen only (the folder is unparented,
   not rebuilt) and they come back when you get off; others always see them.
2. `Data.Manning.Camera.FadeTo` 0.75 -> 0.86.
3. `TurretTagController`: the tags of a mounted or manned turret are hidden whether or not their anchor point is on
   screen. The hide rule ran only for tags whose anchor was on screen; on the phone's view the anchor sat just above
   the top edge while the tag hung down into it.

## Round 2: critique
1. Big gun (`round2-desktop-big.jpg`): no column, the view is clear; the gold barrel fades under the crosshair.
   But the key hints under the caption (SPACE START WAVE, E GET OFF) were grey on a bright gold gun and, after they
   dim (35% after 2.5 s, outline included), almost unreadable.
2. Mortar (`round2-desktop-mortar.jpg`): the hammer is now a faint panel; the crosshair area is clear. Accepted: it
   is how the gun looks from behind, and fading it further would make the gun look missing.
3. Phone (`phone-manning.jpg`): the gun's tag is gone; FIRE, GET OFF, the caption and the roll bar don't touch.

## Round 2: fixes
1. `ManningHud`: the hint words' dark outline is 2 px (was 1.5) and fades only half as much as the text when the row
   dims; `Caption.HintSettled` 0.35 -> 0.15.

## Round 3
`round3-desktop-hints.jpg`, the Meteor Hammer in a break, 4 s after getting on (hints dimmed): SPACE START WAVE and
E GET OFF read clearly over the gold barrel; the key caps stay dark and the outline holds. Nothing left to fix here.

## Gold while manning (user decision 2026-12-17, "keep it so u have to walk to the gold")
Wave 1 fought from the Rivet Gun: 16 gold piles fell, all 14-97 studs from the gun (pickup radius 9); none was paid
while on the gun. After getting off, walking 14 studs to the nearest paid 2, and going to the rest paid all 16
(Coins 330 -> 430). TESTING.md Manning step 8 holds.

## Not done, or not sure
- Co-op (check 13): needs 2 players.
- Sounds (whir, clank, firing): need your ear.
- Gamepad button pictures in the key row and right-stick aim, touch drag-to-aim: not seen.
- A turret whose fortress room is cut down or grows back (D19) gets you off (it is mounted again by the server):
  by design, not tried here.
- The PHOTO button came up 1.6 s after a forced Legendary pull while on the gun, before a cutscene would end. That
  timing belongs to photo mode, not to manning; noted, not changed.

## Round 5 (2026-12-17): the three manning asks of 2026-12-17, checked in Studio

Asks: "the turret goes double in height so ur able to see past the structure ur on", "it should just be a marker
thing in the middle when ur manning it", "the man turret pop up option should be much smaller and opaque. and
requeires u to literally be right next to the turret".

**Lift and see-through.**
- **Roof turret:** a Rare Icicle Launcher on a Void Barn Fortress roof, manned during a wave.
  - Root at y 19.6, turret pivot 12.9; the barn faded, 41 of 41 parts.
  - The gunner's-eye view looks down through the roof and shows the monsters at every wall
    (`r4-desktop-roof-seethrough-monsters-at-walls.jpg`); 54 kills in 4 s of manned fire.
- **Ground turret:** a Legendary Hexbolt Arbalest.
  - The feet stand on the gunner's step 9.1 studs above the turret's floor; the gun is 7.5 tall, so the eye sits at
    about twice the gun's height (`r5-desktop-ground-lift-gunner-view.jpg`).
- **Getting off:** puts you down beside the turret. Nothing stays faded or hidden, and the step is gone.

**Gun hidden.**
- **Rare Icicle:** all 19 parts hidden, only the crosshair and the caption show (`r4-desktop-manning-no-gun-crosshair-only.jpg`).
- **Legendary Arbalest (ground):** all 81 parts hidden (`r5-desktop-manning-legendary-arbalest-no-gun.jpg`).
- **Legendary Magma Mortar (roof, phone):** all 80 parts hidden, and the barn faded, 42 parts (`r5-phone-manning-mortar-no-gun.jpg`).
- **Getting off:** every part came back.

**The card and the reach.**
- **Ground turret:** the prompt is on 1.5 and 2.5 studs from the hitbox's side and off from 3.5 (`Manning.Reach` 3).
  The server refused a mount from 6 studs: "Get closer to man it" (`r4-desktop-refused-from-6-studs.jpg`).
- **Size:** 128 × 28 px on desktop. On phones it is 164 × 44, because the card is the button there
  (`r5-desktop-card-small-glass.jpg`, `r5-phone-card-ground.jpg`).
- **Found and fixed (roof turrets):** Roblox only shows a prompt whose spot is on screen. From inside the room the
  roof hides the gun, so no card showed and E did nothing.
  - **Fix:** the prompt now hangs on an attachment (`ManPromptAt`) that `ManningController` keeps under the gun,
    at `Data.Manning.Roof.PromptHead` (1.5) studs above your root.
  - **After the fix:** the card shows from inside the room (`r5-phone-card-roof-inside-room.jpg`), and a tap on it
    mounted the roof Mortar on the phone. Outside the wall (9 studs from the gun) it stays off.
- **Not drawn on top in captures:** no AlwaysOnTop billboard draws in Studio 0.750 right now. That includes the
  card, the gold markers and the damage numbers.
  - **Test:** a red AlwaysOnTop box and a green normal one at the same spot; only the green draws. It is the same in
    a playtest and in Edit mode with no game script running (`r5-studio-alwaysontop-test-only-green-draws.jpg`,
    `r5-edit-mode-alwaysontop-test-only-green-draws.jpg`).
  - **Earlier:** on the morning of 2026-12-17 the old card, AlwaysOnTop too, drew in captures (`desktop-prompt.jpg`).
  - **The card captures above:** AlwaysOnTop was switched off on the live card just for the shot.
  - **Unknown:** whether Studio's own window draws them (only a person can see that) and whether the live client is
    affected.
