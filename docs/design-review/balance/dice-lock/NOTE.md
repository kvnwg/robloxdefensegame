# Dice that need a rebirth: review (2026-12-17, PC)

Check 3a of `../BRIEF.md`. The look comes from the cloud session's `DicePanel` / `LobbyDiceShop`: a die you can't buy yet shows a grey **REBIRTH N** button with the `Lock` icon (the steel-blue locked chest of `Data.Icons`). Nothing was changed in this review.

## Round 1 (desktop, fresh profile, 1B Coins, Ruby bought)

- `r1-desktop-lock-icon-not-loaded.jpg`: on the first open in a fresh Studio session the buttons showed "REBIRTH 1" with no chest. The image hadn't drawn yet. It was there a moment later (fetch status Success, properties right), and it shows at once on every later open. Not changed: the loading screen already preloads every `Data.Icons` image; this only happens when the panel opens before that preload is done.
- Locked grey is the same grey as EQUIPPED. The chest tells them apart, and the price stays in gold beside it, so a locked die still reads as "costs this, later".

## Round 2

- `r2-desktop-rebirth0-locked.jpg`: Sapphire and Ruby BUY; Amethyst, Obsidian and Crystal REBIRTH 1 with the chest. "REBIRTH 1" fits with room to spare.
- `r2-desktop-pedestal-card.jpg`: the lobby pedestal of Amethyst: "Unlocks at Rebirth 1 (price then: 1.8M Coins)" in gold, and a REBIRTH 1 button with the chest.
- `r2-desktop-pedestal-tap.jpg`: tapping it flashes "Unlocks at 1 rebirth" in red.
- `r2-desktop-rebirth1-unlocked.jpg`: after one rebirth (wave 50 reached solo, then REBIRTH), Amethyst, Obsidian, Crystal and Platinum show BUY and Diamond shows REBIRTH 2.
- `r2-phone-locked.jpg` (iPhone 17 Pro, landscape): "REBIRTH 1" and the chest fit the button on a phone.

The server refuses too: `ShopRequest("BuyDie", "Amethyst")` with 1B Coins at 0 rebirths answered `false Unlocks at 1 rebirth`.
