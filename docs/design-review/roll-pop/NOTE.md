# Roll pop and Luck badges (2026-12-14)

User request: "refer to what it looks like exactly on the video i had sent u ... i dont want a rolling down animation, use that sort of blooming pop up one".

Desktop is 1450x772 in Studio. Phone is the iPhone 17 Pro in the Device emulator (landscape, 750x381 viewport). Frames come from MCP video recordings of a solo Grasslands run. Results were sent straight from the server so every case could be shown in order.

## What the reference does (studied frame by frame, 60 fps)
- **No reel.** Each result appears in the same top-centre spot. The item (3D model on a tier-coloured hexagon crystal) starts at about 0.7 scale and blooms to full size in about 0.2 s while a soft glow in its tier colour swells behind it. The next roll replaces it in place.
- **The first Luck multiplier of a chain:** the item makes way. A big soft glow in the badge colour with faint rays appears, with a large "X2" that shrinks for about 0.17 s, then the badge pops in.
- **The badge:** a scalloped clover (8 round bumps, a thick black outline, a soft drop shadow) with a darker inner band and four leaves whose seams draw an X. The text is a bright lime (or light blue) with a heavy black stroke.
- **Later multipliers** land about 1.45x big where the item was and shrink to size.
- Little four-leaf clovers in the badge colour scatter across the whole screen.
- **Layout:** badges sit in a row left of the slot, and the row plus the slot are centred on screen together (about one badge width apart). When an item lands, the badge in the slot slides left and the item pops in beside it.

We keep our own D2 rule (the next item uses up the chain). So after the item lands beside the badges, they fly into it, it flashes and the slot slides back to the centre.

## Round 1 (`r1_*`)
- `r1_item_pop`, `r1_luck_intro`, `r1_chain_row`: the bloom, the burst intro and the centred row work.
- **The item landed on top of the badge** (the badges flew in at once). Fixed: the badge moves into the row first, the item blooms in beside it, and the badges fly in after `Badges.UseDelay` (0.4 s).
- **During a rare-pull cutscene the badges stayed on screen, zoomed huge.** Fixed: they pop away before the zoom (`consumeRow(true)`).
- **A dark navy disc behind every item** (`r1_item_pop`). The reference has a coloured glow there, not a dark one. It is now a deep shade of the tier colour (`Slot.BackingDarken`).
- `r1_badge_closeup` next to the reference: our leaves made a "+" where the reference's make an X, the text fill was washed out, and the text was a little large.

## Round 2 (`final_*`)
- **Badge:** leaves on the diagonals (X seams), a darker inner band, text in a bright version of the badge colour (`RevealController.BadgeText`), text box 0.66 x 0.38 of the badge (`final_badge_closeup`).
- **Phone** (`final_phone_*`): the slot, three badges and an item fit under the wave card with room to spare. Badge text and odds stay readable.
- **Rare pulls:** an Epic after a x60 chain lands beside the badges with its glow and rays (`final_epic_after_chain`). An Infinite cutscene starts with no badges left on screen (`final_cutscene_clears_badges`).
- **Live Auto Roll** (`final_live_autoroll`): the server rolled x2, then x10, then an Uncommon at x20 Luck. It lands beside the two badges, as in the reference.
- **Bug found and fixed:** on rainbow tiers (Infinite) the glow painter was called before it was defined and errored every frame. It is now declared earlier, and the Output is clean through an Infinite pull and a rainbow x1000 badge.
- **Roll pace:** `GameConfig.Reveal.BaseSeconds` goes back from 2.4 to 1.2. It was doubled only to make room for the reel. Auto Roll now gives about 8 results in 12 s, closer to the reference.

## Known
- Your own overhead name tag can sit behind the slot from the default camera. It is a world label and the slot draws on top of it.
- The roll sounds are unchanged: the landing ding (`ReelStop`) plays on every pop, plus the jackpot ping, bells and jingle on Luck badges. The prize-wheel ticks went with the reel.
