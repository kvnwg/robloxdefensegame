# Shop: Jackpot Spins, Mega Jackpots and new passes (user decision 2026-12-16)

The user, word for word:
> i want jackpot spins, x1000 luck on ur next roll. 49 for one spin, 239 for 5, and 10 spins for 499.
> mega jackpots are the same thing but x10 000 and multiply the price by 9.5
> double roll is 799 and unlocks permanently, vip ads chat tag, trail, 1.5x money 1.5x luck .
> just 1.5 luck is 199 rbx.
> 2x cash is same price. 3x luck is 499 robux
> double rolls speed is 249 rbx

Each of these is a line in `docs/FIXES.md`. Build them in Studio, then move each line to Done with its proof.
Items the user didn't mention stay as they are: +20 Slots, Luck Potion, 3 Luck Potions, Trait Rerolls, Revive.

**Decided 2026-12-16** (the user: "keep vip in double roll, round mega up"): VIP is part of the Double Roll pass
(R$ 799), not a pass of its own, and the Mega Jackpots cost R$ 466 / 2,271 / 4,741 (x 9.5, rounded up). The table
and section 8 below are updated to match; the key names and code sketches further down are the cloud session's
plan, and the built names are in `Data.Monetization` (`Mega1`, `DoubleRoll` with the VIP perks, ...).

## 1. What's sold

| Key | Kind | Price | What it does |
|---|---|---|---|
| JackpotSpin1 / 5 / 10 | product | R$ 49 / 239 / 499 | 1 / 5 / 10 Jackpot Spins: x1,000 Luck on one roll |
| MegaJackpot1 / 5 / 10 | product | R$ 466 / 2,271 / 4,741 | 1 / 5 / 10 Mega Jackpots: x10,000 Luck on one roll (the Jackpot prices x 9.5, rounded up to whole Robux; user decision 2026-12-16) |
| DoubleRoll | pass | R$ 799 | every roll lands two results, plus VIP: VIP chat tag, VIP trail, 1.5x Coins, 1.5x Luck (user decision 2026-12-16: no separate VIP pass) |
| Luck15x | pass | R$ 199 | 1.5x Luck |
| Luck3x | pass | R$ 499 | 3x Luck |
| DoubleCash | pass | R$ 199 (was 399; asked, see 8) | 2x Coins |
| QuickRoll | pass | R$ 249 (was 149) | renamed "2x Roll Speed": rolls come twice as fast |

Prices here are only labels: the real price is set when the pass or product is created on the Creator Dashboard.

`Data.Monetization`, new and changed entries (keep the keys of existing passes: saves use them):

```lua
Monetization.GamePasses = {
	DoubleRoll = { Id = 0, Name = "Double Roll", Description = "Every roll lands two results.", PriceLabel = "R$ 799", Order = 1, Results = 2 },
	VIP        = { Id = 0, Name = "VIP", Description = "VIP chat tag, VIP trail, 1.5x Coins and 1.5x Luck (solo).", PriceLabel = "R$ 499", Order = 2, LuckMult = 1.5, CoinMult = 1.5, ChatTag = true, Trail = true },
	Luck3x     = { Id = 0, Name = "3x Luck", Description = "3x Luck on every roll (solo).", PriceLabel = "R$ 499", Order = 3, LuckMult = 3 },
	Luck15x    = { Id = 0, Name = "1.5x Luck", Description = "1.5x Luck on every roll (solo).", PriceLabel = "R$ 199", Order = 4, LuckMult = 1.5 },
	DoubleCash = { Id = 0, Name = "2x Coins", Description = "Earn double Coins from everything (solo).", PriceLabel = "R$ 199", Order = 5, CoinMult = 2 },
	QuickRoll  = { Id = 0, Name = "2x Roll Speed", Description = "Rolls come twice as fast (stacks with Roll Speed and the Speed potion).", PriceLabel = "R$ 249", Order = 6, RevealMult = 0.5 },
	ExtraSlots = { Id = 0, Name = "+20 Slots", Description = "+20 inventory slots in every run.", PriceLabel = "R$ 199", Order = 7, Slots = 20 },
}

-- Products: add these, keep the existing ones (Tab = "Items").
JackpotSpin1  = { Id = 0, Name = "Jackpot Spin", Description = "x1,000 Luck on one roll.", PriceLabel = "R$ 49", Order = 1, Tab = "Jackpots", Grant = { Kind = "Jackpot", Tier = "Jackpot", Amount = 1 } },
JackpotSpin5  = { Id = 0, Name = "5 Jackpot Spins", Description = "x1,000 Luck on five rolls.", PriceLabel = "R$ 239", Order = 2, Tab = "Jackpots", Grant = { Kind = "Jackpot", Tier = "Jackpot", Amount = 5 } },
JackpotSpin10 = { Id = 0, Name = "10 Jackpot Spins", Description = "x1,000 Luck on ten rolls.", PriceLabel = "R$ 499", Order = 3, Tab = "Jackpots", Grant = { Kind = "Jackpot", Tier = "Jackpot", Amount = 10 } },
MegaJackpot1  = { Id = 0, Name = "Mega Jackpot", Description = "x10,000 Luck on one roll.", PriceLabel = "R$ 465", Order = 4, Tab = "Jackpots", Grant = { Kind = "Jackpot", Tier = "Mega", Amount = 1 } },
MegaJackpot5  = { Id = 0, Name = "5 Mega Jackpots", Description = "x10,000 Luck on five rolls.", PriceLabel = "R$ 2,270", Order = 5, Tab = "Jackpots", Grant = { Kind = "Jackpot", Tier = "Mega", Amount = 5 } },
MegaJackpot10 = { Id = 0, Name = "10 Mega Jackpots", Description = "x10,000 Luck on ten rolls.", PriceLabel = "R$ 4,740", Order = 6, Tab = "Jackpots", Grant = { Kind = "Jackpot", Tier = "Mega", Amount = 10 } },
```

`GameConfig.Jackpot`:

```lua
Jackpot = {
	Tiers = {
		Jackpot = { LuckMult = 1000, Label = "x1,000", Name = "Jackpot Spin" },   -- gold
		Mega    = { LuckMult = 10000, Label = "x10,000", Name = "Mega Jackpot" }, -- rainbow
	},
	SoloOnly = true, -- co-op ignores personal boosts (D5); the spins stay saved for a solo run
},
```

## 2. Jackpot Spins and Mega Jackpots
- **Stock:** profile `JackpotSpins = { Jackpot = 0, Mega = 0 }` (ProfileTemplate), mirrored to player attributes
  `JackpotSpins` and `MegaJackpots`. `MonetizationService` grants `Kind = "Jackpot"` by adding `Amount` to the tier.
  Spins never expire.
- **Using one:** a JACKPOT button (section 7) asks the server to arm a tier. The server checks: a solo run is active,
  the stock of that tier is above 0, and nothing is armed yet ("One jackpot at a time"). Then the jackpot roll happens
  as soon as the roll gap allows, with Auto Roll on or off, and waits for a cutscene that is playing.
- **Buying one during a solo run** arms it right away when nothing is armed. Bought in the lobby or in co-op, it's
  saved for the next solo run.
- **The stock goes down when the roll happens,** not when it is armed. If the run ends first, it disarms and nothing
  is used.
- **The jackpot roll** (in `RollService:Roll`, before the D2 multiplier roll):
  - It always lands an item, never a Luck badge: a paid spin must never turn into an x2.
  - Luck = `GetLuck` x the chain x the tier's `LuckMult`. It resets the chain like any item.
  - The reveal and the announcements judge the pull at the player's Luck without the jackpot: pass
    `RollMath.EffectiveOdds(item.Chance, luck / LuckMult)` as `forcedOdds` to `GiveItem`. So a good hit still gets
    the SURGE or CATACLYSM, instead of a quick pop because x1,000 made it easy.
  - The `RollResult` carries `Jackpot = "Jackpot" | "Mega"` and `LuckUsed` (the boosted Luck). Server and global
    announcements say it was a Jackpot Spin or Mega Jackpot.
  - With Double Roll, both results of the jackpot roll use the jackpot's Luck.
- **Solo only** (D5). In co-op the button is hidden, and the spins stay saved.
- **Roblox rules for paid random items:** a jackpot pays for a better random item, so:
  - The shop shows the odds before the purchase (section 7).
  - Players for whom `PolicyService:GetPolicyInfoForPlayerAsync(player).ArePaidRandomItemsRestricted` is true can't
    buy jackpots: the client never prompts the purchase, and the cards say "Not available in your region".

## 3. Double Roll
- With the pass, every roll (auto, manual or jackpot) resolves two outcomes for the price of one, in order. The second
  uses the chain the first leaves. Each outcome is an item or a Luck badge as usual (D2).
- Both `RollResult`s carry `Pair = { Id = <roll id>, Index = 1 | 2, Of = 2 }`, so the client shows them together.
- **Only one cutscene per roll:** work out both items first. Only the rarer may plan a SURGE / CATACLYSM, and the
  other shows in the slot.
- Each result goes through the bag (`DiscardOverflow`) and counts as a roll in Stats and quests.
- Works in co-op too, like 2x Roll Speed (the pass already applies there).

## 4. Luck, Coins and speed passes (data-driven)
`LuckService` stops checking passes by name. It multiplies the fields of every pass the player owns:
- **`GetLuck`:** `LuckMult` of every owned pass (VIP 1.5, Luck15x 1.5, Luck3x 3; all three = 6.75x). Solo only:
  co-op returns its preset before this, as now.
- **`CoinMultiplier`:** `CoinMult` (2x Coins 2, VIP 1.5; both = 3x). Solo only, as now.
- **`RevealSeconds`:** `RevealMult` (2x Roll Speed 0.5). Everywhere, as now.
- **`InventorySlots`:** `Slots` (+20 Slots). Everywhere, as now.
- The Luck readout in the HUD and the Odds list include the pass Luck, like everything else in `GetLuck`.

## 5. VIP
- **Chat tag:** a client script uses `TextChatService.OnIncomingMessage`. When the speaker has the attribute
  `Pass_VIP`, it puts a gold "[VIP]" before the name. Check that the place uses `TextChatService`, not the legacy
  chat.
- **Trail:** while `Pass_VIP` is set, the server gives each character a Trail between two attachments on the
  HumanoidRootPart, gold fading to white. Keep it subtle at running speed and readable on a phone.
  - A Settings toggle "VIP trail", on by default, saved like the other effect toggles.
- 1.5x Coins and 1.5x Luck come from section 4.

## 6. 2x Roll Speed
The Quick Roll pass keeps its key `QuickRoll` and its effect. Only its name, description and price label change.

## 7. Shop and HUD
- **Shop tabs:** JACKPOTS (first), PASSES, ITEMS. Products have `Tab`; existing ones are "Items".
- **Jackpot cards:**
  - Jackpot Spin x1 / x5 / x10 are gold. Mega Jackpot x1 / x5 / x10 are rainbow, like the Infinite tier's colours.
  - Each card has its Luck label ("x1,000 Luck on one roll"), "You have N" and the price.
  - Each card has an **ODDS** button: the chance of each rarity tier on one jackpot roll at the player's Luck now
    (Luck x 1,000 or x 10,000, the same math as the roll), shown before buying.
- **Pass cards** get the new names and prices. Double Roll and VIP are the two big cards.
- **JACKPOT button**, only in solo runs, next to the roll slot or the roll bar:
  - A gold button with the stock as a badge, and a rainbow MEGA button when the player has Mega Jackpots.
  - Pressing it arms and rolls. With none left, it opens the JACKPOTS tab.
- **Jackpot build-up:**
  - The slot slams a gold "x1,000" badge (rainbow "x10,000" for Mega) with the KACHING.
  - The ticker spins longer with gold flashes, then the result lands.
  - After that the normal reveal rules apply (section 2).
- **Double Roll in the slot:** two results side by side, blooming together. Luck badges in a pair behave like
  normal badges.
- **Featured offer:** the rocking offer in the HUD can show Jackpot Spins.

## 8. Asked the user (build with these defaults until they answer)
1. **VIP price:** answered 2026-12-16: VIP stays inside Double Roll (R$ 799), no pass of its own. Mega rounding: up.
2. **10 Jackpot Spins for R$ 499 cost 49.9 a spin**, more than 10 singles (R$ 490). The same goes for 10 Mega
   Jackpots (R$ 4,740 against R$ 4,650). The user's numbers stay until they answer; the cloud session suggested
   R$ 449 (Mega R$ 4,265).
3. **"2x cash is same price"** was read as R$ 199, the same as 1.5x Luck. It was R$ 399.

## 9. Process
- **Design quality bar (CLAUDE.md):** desktop and phone screenshots, at least 2 critique rounds, for:
  - the shop tabs and the jackpot cards with ODDS
  - the JACKPOT and MEGA buttons
  - both jackpot build-ups
  - the Double Roll slot
  - the VIP tag and trail

  Save them with a NOTE.md in this folder.
- **Test in Studio** with the shop's TEST buttons (every Id is 0 in Studio). Read the numbers back in the Output:
  - Luck with each pass and all of them
  - Coins with 2x Coins and VIP
  - seconds per roll with 2x Roll Speed
  - the stock before and after a jackpot roll
  - the Luck the jackpot roll used, and that it landed an item
  - two results per roll with Double Roll
  - co-op: no JACKPOT button, preset Luck, Double Roll still on
- **Docs:**
  - Add D20 to CLAUDE.md with what was built.
  - Update the Monetization line in "Needs the user": the dashboard now needs 4 new passes (Double Roll, VIP,
    1.5x Luck, 3x Luck) and 6 new products (Jackpot Spin x1 / x5 / x10, Mega Jackpot x1 / x5 / x10), and the new
    prices for 2x Coins and 2x Roll Speed.
  - Add the test steps to `docs/TESTING.md`.
  - Move each FIXES.md line to Done with its proof.

## Done when
- [ ] TEST buys add 1 / 5 / 10 Jackpot Spins and Mega Jackpots, and the counts survive a rejoin.
- [ ] A jackpot roll uses x1,000 or x10,000 Luck (Output), always lands an item, and lowers the stock by one.
- [ ] A good jackpot hit plays the SURGE or CATACLYSM, and the announcement names the jackpot.
- [ ] Jackpots can't be used in co-op, and their stock is kept.
- [ ] The ODDS view shows every tier's chance for a jackpot roll. With paid random items restricted (forced in
      Studio), jackpots can't be bought.
- [ ] Double Roll: two results per roll, shown together, one cutscene at most.
- [ ] 1.5x Luck, 3x Luck and VIP multiply Luck (6.75x with all three). 2x Coins and VIP multiply Coins (3x with both).
      All are solo only.
- [ ] VIP: gold [VIP] tag in chat, the trail, and its Settings toggle.
- [ ] 2x Roll Speed halves the seconds per roll. Names and prices in the shop match section 1.
- [ ] Screenshots and NOTE.md in this folder, and CLAUDE.md, TESTING.md and FIXES.md updated.
