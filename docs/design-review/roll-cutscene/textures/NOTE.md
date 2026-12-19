# New effect textures for the rare-pull cutscenes and the bag catch (2026-12-19, draft)

FIXES lines (2026-12-19): "it looked super cheap the way the cracks inn the screen looked", "and the circle around it
looked cheap", "the splash on the button was awful".

## Why they looked cheap
The cutscenes and the bag catch use no images at all. Every crack is a chain of 2 px white frames, every ring is a
`UIStroke` on a round frame (one hard line of even width), and the CATACLYSM shatter is flat dark-navy polygons. The bag
catch flies a white streak across the HUD and opens a thin outline ring. On top of a 3D scene they read as vector
doodles.

## Stock first
The Creator Store's free effects are mostly anime combat packs, many of them re-uploads of other people's packs ("not
mine just saving"); the good complete packs are paid (we don't buy). The glass-crack decals are photos of real glass,
which clash with the stylized look. No candidate could be looked at in context yet: Studio was in the user's playtest.

## What was made instead (`tools/vfx/texgen.py`, output `assets/vfx/`)
White on transparent, tinted in game in the pull's tier colour (`ImageColor3`), so one set serves every tier.

| Image | Size | Replaces |
|---|---|---|
| `fx_fissure1/2/3` + `fx_fissure_glow1/2/3` | 1024 / 512 | the screen and orb cracks: bold zig-zag fissures of light in three growth stages (the crack spreads stage by stage), a crisp white core over a wide glow in the tier colour |
| `fx_ring` | 512 | every `UIStroke` ring (the orb ring, the stamp circle, the shockwaves, the bag catch ring): a bright rim with a streaked trail fading inside it, the way a shockwave front looks |
| `fx_glow` | 256 | the gradient-on-a-circle glows: a hot core in a wide soft bloom |
| `fx_glint` | 512 | the sparkles: a four-point star with long thin rays and two faint diagonal ones |
| `fx_shards` | 512 (2 x 2) | the dark shatter polygons: four glass shards, see-through, with bright edges and a glint line |

`board.png`: the fissure stages (blue, last one violet), the ring (gold), the glow, the glint and the shards.

## Next (after the images are uploaded)
- CATACLYSM Fracture: the fissures spread from the orb in three snaps (stage 1, 2, 3, each with the crack sound and a
  shake) over the dimmed screen; the orb gets `fx_fissure1` cut to its circle. Shatter: a white flash, the fissure layer
  bursts outward and fades, glass shards fly out from it, an `fx_ring` shockwave.
- Rings: every `D:Ring` becomes an `fx_ring` image that grows and fades; the ritual's ground rings (3D) become a ring
  decal on the ground in the same texture.
- Bag catch: the pull's own picture shrinks and flies into the button (no white streak), and the button catches it
  with an `fx_glow` bloom, one `fx_ring`, `fx_glint` sparkles that fall with a little gravity, and a "+1".
- Then the Studio checks: both cutscenes and the catch filmed frame by frame on desktop and phone, two critique rounds.

# In Studio (2026-12-19): rounds 1 and 2

The 10 images were uploaded (user: "ok go") and every ring, spark, crack, glass piece, ground ring and the bag catch
now draws with them (`RollPresentation.FxImages`). The bag catch has its own review in `../../bag-splash/NOTE.md`.

## The circle (rings)
- **Round 1, desktop:** every `D:Ring` is a ring of light that grows, turns a little and fades. That covers the orb's
  beat rings, the collapse rings and the shockwaves. The ritual's ground rings are one textured ring part each (they
  were 36 neon segments). The orb's rings read as soft glowing rings in the tier colour, the colour stepping up as the
  odds climb.
- **Round 2, phone** (`surge-rings-phone.jpg`): the beat rings stack into concentric rings of light (3.33 s). The
  collapse ring at the black frame is small and clean.
- **Still cheap, the stamp:** the "1 in N" stamp still grew a ring. Caught mid-growth, its soft inner trail read as a
  see-through bubble behind the text (4.73 s).
- **Fix, the stamp:** it now lands with a flash, not a ring: a white four-point glint that opens and closes over a
  bloom in the tier colour, at the end of its text.
- **Check:** `stamp-flash-desktop.jpg` shows the stamp landing with nothing round behind it, in both the SURGE and the
  CATACLYSM. The flash itself lasts 0.46 s and fell between the 10 fps frames.
- **Found on the way, the pillar's light:** after the CATACLYSM the light column's PointLight flooded the plaza in the
  tier colour for its whole 4 s linger. This was there before this work. It now dims to a faint glow at once
  (`PullWorldFx` Linger), and the flood lasts about 0.6 s, during the camera's return.

## The cracks
- **Round 1, desktop** (`cataclysm-desktop-v1-cracks-and-glass.jpg`): the glass is good. After the shatter the pieces
  read as glass flying out and falling.
- **Cheap, the cracks:** the first crack images are far too heavy. They show as thick neon violet lightning over the
  whole screen (cores about 20 px), and their glow washes the world violet through the ritual.
- **Round 2, values only:** the glow was turned down (`CrackGlow` 0.3, `RitualCracks` 0.7, a softer blow-out). It is
  better, but on the phone (`cataclysm-phone-v1-cracks.jpg`, 3.9 to 6.9 s) it is still lightning, not cracked glass.
  The shape of the cracks is the problem, not their brightness.
- **New crack images, drawn but not uploaded** (`fissure-v2-preview.jpg`, composited offline over a frame of the
  recording): struck glass, not lightning.
  - 11 straight cracks at uneven gaps run out from the point. Some stop early, some fork.
  - Bent, broken ring cracks join them, fewer farther out, with short splinters.
  - A crushed zone surrounds the point, and a few panes catch the light.
  - The cores are about 6 px at the centre down to 1.2 px. The glow is tight.
  - Each stage reaches unevenly round the circle.
- **Tuning for the new images:** `FissureReach` is set for them (0.3, 0.64, 1). They are in `assets/vfx/` and
  `tools/vfx/texgen.py`. Uploading them replaces the 6 crack ids in `RollPresentation.FxImages`.

## The new cracks in Studio (2026-12-19, rounds 3 to 5)
- **Uploaded** with the user's OK ("yes"): the 6 thin glass-crack images replace the crack ids in
  `RollPresentation.FxImages` (`Fissure`, `FissureGlow`).
- **Round 3, desktop** (`cataclysm-desktop-r3-stacked-glow.jpg`): the cracks have the new glass shape, but they still
  show as thick violet bands from 4.06 to 6.9 s, and as a violet smear when the glass goes (7.53 s).
- **The real cause, a bug:** each crack stage started a 0.3 s glow fade-in, and the next stage snapped in after
  0.07 s while it still ran. The old tween kept setting the earlier stage's glow back to 0.3, so all three glows stayed
  on screen. The ritual fade then dimmed only the last one, and the other two held through the whole ritual (read back
  in Studio: `Glow1=0.30 Glow2=0.30` at every sample from 3.6 to 7.2 s). The first crack images had the same bug, which is part of
  why they looked like lightning.
- **Fix:** a new stage cancels the last stage's glow tween before it shows (`PullCutscene` Cracks). Only one stage is
  on screen at a time (read back: one `Glow` and one `Core` at each sample).
- **Tuning:**
  - The glow snaps in softer (`CrackSnapGlow` 0.4).
  - It flares less on the ritual beats (`CrackFlare` 0.15).
  - The cracks fade further while the world shows (`RitualCracks` 0.82).
  - On the shatter, the glow goes at once and only the crisp white lines fly apart with the glass. Blown up with them,
    the glow had been a blurry violet smear.
- **Round 5, desktop** (`cataclysm-desktop-r5-glass-cracks.jpg`):
  - 3.54 s: the first snap is crisp white struck glass round the orb.
  - 4.07 s: the last stage is fine violet lines with a tight glow, on the black.
  - 5.07 s: the cracks are faint over the world through the ritual.
  - 7.07 s: they light up again before the glass goes.
  - 7.28 to 7.34 s: they blow out as white lines while the glass flies.
- **Round 5, phone** (`cataclysm-phone-r5-glass-cracks.jpg`, 750 x 381): it reads the same, and no line is too thick
  for the small screen.
- **Left for the user's verdict:** whether the cracks now look like breaking glass. A short ring of light still runs
  out at the edges when the glass goes (7.28 s). It is the shatter's shockwave, textured like the others.
