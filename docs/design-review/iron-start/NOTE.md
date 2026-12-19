# New players start on the Iron die (Studio check, 2026-12-18, PC)

FIXES line (2026-12-18): "sure" (the answer to "Should new players start with the Iron die?"). D20 in CLAUDE.md,
TESTING "Starting dice (Iron)". Code: `Data.Dice.Start` / `StartOwned`, `ProgressionService:EnsureStartDice`,
`DicePanel`, `RebirthPanel`, `AdminController`.

## Measured (`../day-2026-12-17/STUDIO.md` Part 18 item 1)
Every Play starts a new profile (in-memory saves).
- **A fresh Play:** 300 Coins, Luck x5, Iron equipped; Wooden, Stone and Iron owned. No "start dice" line in the
  Output.
- **SET AS NEW PLAYER:** "Progress set to a new player's". After a Gold die, BACK TO IRON gave "Dice back to Iron",
  with Gold gone.
- **An older save** (DEBUG `OldSaveDice`): `[ProgressionService] <player>: start dice: Stone, Iron given; Iron die
  equipped (was Wooden)`.
- **A rebirth** (DEBUG Unlock worlds, then the Gold die and a Luck hex): Coins 0, every hex 0, Iron equipped; Wooden,
  Stone and Iron owned, Gold gone. Luck x8.66 = x5 Iron × x1.5 rebirth × x1.155 from Index rewards earned earlier in
  that session.
- **RESTORE:** "Your real progress is back".
- **Play log:** the header ends `m_dmg_end,night`, and rows end in the wave's night share (Desert always `0.00`).
  `playlog_extract.py` adds "| N of M wave(s) mostly at night" to its summary, and older logs without the column still
  read.

## Dice tab (Upgrade menu)
### Round 1 (desktop, lobby)
`dice-tab-desktop-r1.jpg`: "Die: Iron  Total Luck: x5". Wooden FREE with EQUIP, Stone 100 Coins with EQUIP, Iron 250
Coins with EQUIPPED, then Gold 1.3K, Emerald 7.9K and Sapphire 46K with BUY.
- **Wrong:** the three dice a new player already owns still showed a price (FREE, 100, 250). Next to EQUIP they read as
  if they still cost something.

### Change (7e66303, `DicePanel`)
Dice you own read OWNED in the dim text colour, with no coin icon. Dice you don't own keep the gold price.

### Round 2 (desktop and phone)
- `dice-tab-desktop-r2.jpg` (later in the session: 120 Coins, Total Luck x8): Wooden, Stone and Iron read OWNED in
  grey; Gold and up keep their gold prices and BUY.
- `dice-tab-phone.jpg` (lobby, 300 Coins, x5): the same on a phone. Every text fits.
- **Critique:** the price column now reads two ways at a glance: grey OWNED, or a gold price.
- **Left as is:**
  - Every die has the same rainbow star icon, so the icon doesn't tell the dice apart.
  - On the phone the window shows two and a half rows (Iron is cut at the bottom); the rest needs a scroll.

## Admin die card (PROGRESS tab)
`admin-die-card-desktop.jpg` (in a run), `admin-die-card-phone.jpg` (lobby). The card reads "Any die, given and
equipped. Equipped: Iron (x5 Luck)." Under it is a strip of dice that scrolls sideways (Wooden x1, Stone x2, Iron x5
outlined as equipped, then Gold x12 and up in green), and BACK TO IRON. The status line reads "Luck x8 • Rebirths 0 •
Die: Iron" on desktop and "Luck x5 • Rebirths 0 • Die: Iron" on the phone.
- BACK TO IRON fits its button on both. The strip cuts its last chip at the edge (Emerald on desktop, the die after
  Gold on the phone), which shows that it scrolls.
- **Seen, not changed:** Wooden to Iron are grey and Gold and up green; the card doesn't say what the two colours mean.

## Rebirth tab: "(back to Iron)"
### Round 1 (desktop)
`../menu-tabs/rebirth-tab-lobby-desktop-r1.jpg` and `../menu-tabs/rebirth-tab-run-desktop-r1.jpg`: "Reach wave 50 solo
to rebirth. Resets Coins, upgrades and dice (back / to Iron)."
- **Wrong:** the line wrapped "(back" and "to Iron)." onto two lines. There was also a double space after "solo".

### Change (7e66303, `RebirthPanel`)
The step and what resets each have their own line: "Reach wave 50 solo to rebirth." / "Resets Coins, upgrades and dice
(back to Iron)." One space after the step.

### Round 2 (desktop)
`rebirth-tab-desktop-r2.jpg`: two whole lines, centred in the box, the step in gold.

### Round 1 (phone, lobby)
`rebirth-tab-phone-r1.jpg`: the two lines fit, but they are too small to read on a phone. The tab is scaled down, and
the requirement is the smallest text in it: smaller than the bold "Solo: wave 0/50" bar under it, and far smaller than
the Luck and Coins rows above.

### Change (0db12fe, `RebirthPanel`)
The requirement box is 100 px tall (was 92). Its label is 52 px tall (was 40) with text up to 22 px (was 16). The
progress bar moved down to y 62 (was 50).

### Round 2 (phone, lobby)
`rebirth-tab-phone-r2.jpg`: the two lines read. On the two 627 x 288 captures the second line went from 174 to 203 px
wide, about 17% larger. It is still smaller than the bold "Solo: wave 0/50" under it.
- Desktop after 0db12fe: `../menu-tabs/rebirth-tab-run-finish-desktop.jpg` (in a run, step met): the two lines at the
  larger size, whole and centred, the step in gold. Phone in a run: `../menu-tabs/rebirth-tab-run-finish-phone.jpg`.
- Its buttons were under 44 px on the phone; eb51e24 gives them touch areas (`../menu-tabs/NOTE.md` round 3).
