# Request check: tags over placed things (2026-12-15)

**Problem** (`01`): with turrets mounted side by side on a platform, the tags piled on top of each other:
- two "UNCOMMON 96 DPS" tags;
- the "RARE 440 DPS" tag;
- the platform's own "RARE PLATFORM" tag, all in one spot.

**Fix** (`TurretTagController` declutter, `UI.TurretTag.Declutter`):
- **Ranking:** every frame the tags are ranked: damaged first (their health bar matters most), then rarer, turrets
  before structures, then nearer.
- **Overlap:** a tag whose screen box overlaps an already shown one by more than 20% fades out. It comes back once
  the overlap is under 6%, so it doesn't flicker at the edge.
- **Hosts:** a platform or room with turrets mounted on it hides its own tag while it is undamaged, because its
  turrets' tags are right there. When it is hit, its tag and health bar rise to its turrets' tag height and win
  the spot (`03`), because a mortar in front of the deck hid part of the label. (AlwaysOnTop was tried first, but a
  CanvasGroup doesn't draw inside an AlwaysOnTop billboard.)
- **Box size:** a tag's box is as wide as its widest line as drawn. On a phone (`04`, iPhone 17 Pro) a lantern's
  "LANTERN +18% TURRETS" is wider than the tag itself, so a box at 70% of the tag let two lantern tags run into
  each other.

**After:**
- `02`: one mortar tag and the Rivet Gun's on the platform; the lantern's and the room's tags stay.
- `03`: the damaged platform's tag and health bar sit above its turrets.
- `04`: phone. The Divine lantern's tag gives way to the Cosmic one beside it.

The rest of the checklist was played through in Studio; see `../request-check.md`.
