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
