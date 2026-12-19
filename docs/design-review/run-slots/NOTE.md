# A turret and structure slot every 25 waves (Studio check, 2026-12-18, PC)

FIXES line (2026-12-18): "make it so that u can unlock 1 new turret and 1 new structure every 25 rounds. so 3 becomes 4
turrets allowed to palce". D4 in CLAUDE.md, TESTING "A turret and structure slot every 25 waves". Code:
`LuckService:WaveSlots`, `GameConfig.Placement.Limits` (`WaveStep` 25, `WaveSlotsMax` 3), the pop in
`TurretHotbarController` (`Data.UI.Hotbar.Unlock`).

## The caps, measured
Player attributes `TurretLimit` / `StructureLimit`, no rebirths (`../day-2026-12-17/STUDIO.md` Part 17 item 2):

| When | Turrets / structures |
|---|---|
| Wave 24 | 3 / 3 |
| Wave 26 | 4 / 4 |
| The break before wave 50 | 4 / 4 |
| The break after clearing wave 50, and while wave 51 ran | 5 / 5 |
| An admin start at wave 82 | 6 / 6 |
| CONTINUE from the wave-50 checkpoint | 5 / 5 |
| Wave 75 running | 5 / 5 |
| The break after clearing wave 75, and while wave 76 ran | 6 / 6 |

The last two rows are from a second desktop run (admin start at wave 24, god mode, Prism Lancers and Wooden Fences):
3 / 3 through wave 25, 4 / 4 after it, 4 / 4 while wave 50 ran, 5 / 5 after it, then the rows above.

## Placing the new slot (desktop)
- At 3 / 3 (wave 24's break) a 4th Prism Lancer and a 4th Wooden Fence were refused.
- After wave 25 was cleared both went down: 4 / 4 turrets and 4 / 4 structures, and EQUIP BEST read "Turrets 4/4 ·
  Structures 4/4" (`four-placed-desktop.jpg`). A 5th turret was refused.

## The NEW SLOT pop
When the wave that earns a slot ends, the turret hotbar grows a card: it springs in with your next best turret, and a
gold NEW SLOT tag rises over it and fades.

**Before:** `hotbar-wave-24-phone.jpg`. The break after wave 24 on a phone: 3 slots with three Legendary turrets
(127K, 122K, 122K DPS). The roll gate pill ("Rolling resumes at wave 25") sits right above the bar.

### Round 1 (phone, Device emulator, landscape)
`new-slot-phone-r1-pill-over-tag.jpg`: frames from 5.00 to 5.44 s, cropped to the bar.
- **Wrong:** the roll gate pill ("Rolling resumes next wave") opened at 5.05 s, the same moment the 4th card started to
  spring in. The tag rises in the same place, over the new card. From 5.23 s only "SLOT" shows at the pill's right
  end; "NEW" stays under the pill in every frame after that.
- **Why:** both start at the wave's end. The run state turns to the break, and the pill opens on that a moment before
  the tag is up.
- **Good:** the 4th card (Legendary, 102K DPS) springs in cleanly and the bar stays centred under the chips.

### Changes (0db12fe)
- `TurretHotbarController`: while the tag shows, the player attribute `HotbarNewSlot` is set, for the tag's time
  (`Unlock.TagSeconds`) + 0.4 s.
- `RollGateController`: the pill stays closed while `HotbarNewSlot` is set. It also waits 0.3 s (`NOTE_SETTLE`) before
  it opens at all, because the run state turns to the break before the attribute is set.

### Round 2 (phone and desktop)
- **Desktop:** `new-slot-desktop-r2.jpg` (4.73 to 8.91 s). The 4th card springs in at 5.04 s. The tag is up from 5.33
  to 7.71 s and gone at 8.03 s. The pill opens at 8.31 s. Nothing covers the tag. The cards carry their key numbers
  (1 to 4).
- **Phone:** `new-slot-phone-r2.jpg` (4.94 to 9.22 s). The tag is up from 5.33 to 7.82 s, and the pill comes back at
  8.20 s, after the tag.
  - **Still seen:** in the 5.13 s frame the pill is up over the bar while the 4th card springs in, before the tag
    rises. It is gone by 5.33 s, so it doesn't cover the tag, but it blinks in and out once. The frames are 0.2 to
    0.6 s apart, so it is up for at most about 0.2 s. Not looked into yet.
- **Critique:** the tag reads at phone size: a gold pill with dark text, a little larger than the cards' LEGENDARY
  labels, sitting on the new card's top edge. It overlaps the card's border by a few pixels, which ties it to that card.

### Why the pill blinked, and the fix (eb51e24)
An event log on the client (run state, player attributes and the pill's `Visible`) at the end of wave 25 on desktop:
`WaveLive` false at 234.629 s, the break at .631, `TurretLimit` 4 at .631, `HotbarNewSlot` set at .642; the tag ended
at 237.640 and the pill opened at 237.975. Everything arrives within 13 ms there, inside the 0.3 s wait. The blink in
round 2's phone frame fits the same events arriving more than 0.3 s apart on a slower run: the wait ran out before
the tag was up. It wasn't caught in a log, so that cause is a reading, not a measurement.

`RollGateController` now waits longer after a wave that opens a slot (the wave just cleared is a multiple of
`Limits.WaveStep`, at most `WaveSlotsMax` steps, no wave live): 1.2 s instead of 0.3 s, until the NEW SLOT tag has
shown in that break; after the tag the usual 0.3 s. A first version used 1.2 s for the whole break, and the pill then
opened 1.23 s after the tag ended (phone log); that was too slow.

### Round 3 (phone, after the fix)
- Event log, end of wave 25: `WaveLive` false at 415.081 s, `TurretLimit` 4 at .083, `HotbarNewSlot` set at .089 and
  cleared at 418.097, the pill opened at 418.431 (0.33 s after the tag). Its `Visible` didn't change between the
  wave's end and then, so it never showed over the new card.
- Video frames of the first version's run (not kept) showed the 4th card springing in at
  7.9 s, the tag up over it to 10.4 s and the pill ("Rolling resumes next wave") opening above the hotbar after it.
- The end of wave 50 on the phone also logged no early pill: the cap went to 5 at 127.790 s, the tag at .799, an
  augment pick menu opened over it, and the pill stayed shut.

## Not checked
- EQUIP BEST's bounce when a slot opens, the slot popping after a menu closes, and co-op (TESTING steps 3 and 7; the
  2-player tests are the user's).
