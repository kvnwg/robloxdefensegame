-- Monetization config (Phase 18; shop rebuilt 2026-12-15 after the user's product list).
-- !!! PLACEHOLDER IDS !!! Replace every Id = 0 with the real Game Pass / Developer Product id from the
-- Creator Dashboard after publishing. While an Id is 0 the item can't be bought; in Studio the shop
-- shows a "TEST" button that grants it for free so the effects can be tested.
-- Price is only shown in the UI (the real price is set on the dashboard): set the same number there.
-- Section = the SHOP section it shows in (Data.UI.Shop.Sections). Luck / Coins passes count in solo runs only,
-- like every personal boost (D5); Double Roll and the VIP chat tag and trail count everywhere.
-- Random = a paid random item under Roblox's rules (jackpots, luck boosts, a second random item, rerolls): the shop
-- shows its ODDS before purchase (Util.RollOdds) and players with PolicyService ArePaidRandomItemsRestricted can't
-- buy it (checked on the server, MonetizationService "Prompt"). Kinds: Jackpot | Luck (OddsLuck = its Luck factor)
-- | Double | Trait.
local Monetization = {}

Monetization.GamePasses = {
	-- user request 2026-12-16: "this should be the most important purchasable that costs 1000 robux, and the upgrade is
	-- taht it continues rolling even between rounds". Rolls normally happen only while a wave is fought (plus the First
	-- Round Buff before wave 1, Shared.Util.RollGate); with this pass Auto Roll keeps going between waves too. Shown
	-- first and biggest in the SHOP (ShopPanel hero, Data.UI.Shop.Nonstop). Counts in solo and co-op, like 2x Roll
	-- Speed. Not a paid random item: it doesn't change any odds, only when rolls happen.
	NonstopRolling = { Id = 0, Name = "Nonstop Rolling", Price = 1000, Order = 0, Section = "Featured",
		Description = "Auto Roll keeps rolling between waves too, not only while you fight. Every run, forever.",
		KeepRolling = true },
	-- user request 2026-12-15: "double roll is 799 and unlocks permanently, vip ads chat tag, trail, 1.5x money 1.5x luck"
	DoubleRoll = { Id = 0, Name = "Double Roll", Price = 799, Order = 1, Section = "Featured",
		Description = "Every roll gives you two items. Also unlocks VIP: a VIP chat tag, a VIP trail, 1.5x Coins and 1.5x Luck.",
		Rolls = 2, Vip = true, LuckMult = 1.5, CoinMult = 1.5, Random = "Double", OddsLuck = 1.5 },
	Luck3x = { Id = 0, Name = "3x Luck", Price = 499, Order = 2, Section = "Passes",
		Description = "Triple Luck on every roll, forever (solo).", LuckMult = 3, Random = "Luck", OddsLuck = 3 },
	Luck15x = { Id = 0, Name = "1.5x Luck", Price = 199, Order = 3, Section = "Passes",
		Description = "1.5x Luck on every roll, forever (solo).", LuckMult = 1.5, Random = "Luck", OddsLuck = 1.5 },
	DoubleCash = { Id = 0, Name = "2x Coins", Price = 199, Order = 4, Section = "Passes",
		Description = "Earn double Coins from everything (solo).", CoinMult = 2 },
	QuickRoll = { Id = 0, Name = "2x Roll Speed", Price = 249, Order = 5, Section = "Passes",
		Description = "Rolls come twice as fast (stacks with Roll Speed).", RevealMult = 0.5 },
	ExtraSlots = { Id = 0, Name = "+20 Slots", Price = 199, Order = 6, Section = "Extras",
		Description = "+20 bag slots in every run.", Slots = 20 },
	-- user request 2026-12-17: "add a collect all button that the palyer should be able to purchase. show it after every
	-- round on the top right as one those animated icons. it should be 299 robux. that unlocks it permanetnly." (D31)
	-- After every wave, while gold of yours lies on the ground (D21), a COLLECT ALL icon pops up at the top right
	-- (Controllers.CollectAllController). With this pass a tap pulls every pile of yours into you at once
	-- (MonetizationService "CollectAll" -> CoinDropService:CollectFor, between waves only); without it a tap prompts this
	-- pass. Solo and co-op alike: it saves the walk and changes no number. Not a paid random item.
	CollectAll = { Id = 0, Name = "Collect All", Price = 299, Order = 6, Section = "Passes",
		Description = "After every wave, one tap pulls all your gold on the ground into you. Every run, forever.",
		CollectAll = true },
}

-- Jackpot spins (user request 2026-12-15, "x1000 luck on ur next roll"): a stored charge, solo runs only (D5). Using
-- one slams a x1000 (Mega: x10,000) Luck badge into the slot, then the next roll is an item (never a Luck badge) at
-- your Luck x the chain x Mult; the charge is used by that roll (RollService:QueueJackpot).
Monetization.Jackpots = {
	Jackpot = { Name = "Jackpot", Mult = 1000, Attr = "Jackpots" },
	Mega = { Name = "Mega Jackpot", Mult = 10000, Attr = "MegaJackpots" },
}

-- Grant: what the server gives. Kind = Jackpot | Potion | TraitRerolls | Revive. (Auto Roll is free: no pass or product.)
-- Mega Jackpot prices are the Jackpot prices x 9.5, rounded (user: "multiply the price by 9.5").
Monetization.Products = {
	Jackpot1 = { Id = 0, Name = "Jackpot Spin", Price = 49, Order = 1, Section = "Jackpot", Count = 1,
		Description = "x1000 Luck on your next roll.", Grant = { Kind = "Jackpot", Tier = "Jackpot", Amount = 1 }, Random = "Jackpot" },
	Jackpot5 = { Id = 0, Name = "5 Jackpot Spins", Price = 239, Order = 2, Section = "Jackpot", Count = 5, Tag = "Best Value",
		Description = "Five x1000 Luck rolls.", Grant = { Kind = "Jackpot", Tier = "Jackpot", Amount = 5 }, Random = "Jackpot" },
	Jackpot10 = { Id = 0, Name = "10 Jackpot Spins", Price = 499, Order = 3, Section = "Jackpot", Count = 10, Tag = "Most Spins",
		Description = "Ten x1000 Luck rolls.", Grant = { Kind = "Jackpot", Tier = "Jackpot", Amount = 10 }, Random = "Jackpot" },
	Mega1 = { Id = 0, Name = "Mega Jackpot", Price = 466, Order = 4, Section = "Mega", Count = 1,
		Description = "x10,000 Luck on your next roll.", Grant = { Kind = "Jackpot", Tier = "Mega", Amount = 1 }, Random = "Jackpot" },
	Mega5 = { Id = 0, Name = "5 Mega Jackpots", Price = 2271, Order = 5, Section = "Mega", Count = 5, Tag = "Best Value",
		Description = "Five x10,000 Luck rolls.", Grant = { Kind = "Jackpot", Tier = "Mega", Amount = 5 }, Random = "Jackpot" },
	Mega10 = { Id = 0, Name = "10 Mega Jackpots", Price = 4741, Order = 6, Section = "Mega", Count = 10, Tag = "Most Spins",
		Description = "Ten x10,000 Luck rolls.", Grant = { Kind = "Jackpot", Tier = "Mega", Amount = 10 }, Random = "Jackpot" },
	-- extras kept from Phase 18 (the revive offer sells Revive when the whole team is down)
	LuckPotion = { Id = 0, Name = "Luck Potion", Price = 49, Order = 11, Section = "Extras",
		Description = "2x Luck for 15 minutes.", Grant = { Kind = "Potion", PotionId = "Luck2x", Amount = 1 }, Random = "Luck", OddsLuck = 2 },
	LuckPotion3 = { Id = 0, Name = "3 Luck Potions", Price = 129, Order = 12, Section = "Extras",
		Description = "Three 2x Luck potions.", Grant = { Kind = "Potion", PotionId = "Luck2x", Amount = 3 }, Random = "Luck", OddsLuck = 2 },
	TraitRerolls5 = { Id = 0, Name = "5 Trait Rerolls", Price = 49, Order = 13, Section = "Extras",
		Description = "Reroll item traits.", Grant = { Kind = "TraitRerolls", Amount = 5 }, Random = "Trait" },
	TraitRerolls20 = { Id = 0, Name = "20 Trait Rerolls", Price = 149, Order = 14, Section = "Extras",
		Description = "A big stack of Trait Rerolls.", Grant = { Kind = "TraitRerolls", Amount = 20 }, Random = "Trait" },
	Revive = { Id = 0, Name = "Revive", Price = 99, Order = 15, Section = "Extras",
		Description = "Gets everyone back up once when the whole team is down (one revive per run).", Grant = { Kind = "Revive" } },
}

-- "R$ 499" / "R$ 1,000" style label for the UI (old callers read PriceLabel)
local function commas(n)
	local s = tostring(math.floor(tonumber(n) or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
for _, map in ipairs({ Monetization.GamePasses, Monetization.Products }) do
	for _, e in pairs(map) do
		e.PriceLabel = e.PriceLabel or ("R$ " .. commas(e.Price))
	end
end

-- Product of a pass field (LuckMult, CoinMult, RevealMult, Rolls) over the passes in `owned` (OwnedPasses table).
function Monetization.PassMult(owned, field)
	local m = 1
	if type(owned) ~= "table" then return m end
	for key, p in pairs(Monetization.GamePasses) do
		if owned[key] and type(p[field]) == "number" then m *= p[field] end
	end
	return m
end

-- true if any pass in `owned` (OwnedPasses table) has `field` set to true (e.g. KeepRolling).
function Monetization.PassHas(owned, field)
	if type(owned) ~= "table" then return false end
	for key, p in pairs(Monetization.GamePasses) do
		if owned[key] and p[field] == true then return true end
	end
	return false
end

-- the pass or product with this key, and whether it is a pass
function Monetization.Entry(key)
	if Monetization.GamePasses[key] then return Monetization.GamePasses[key], true end
	return Monetization.Products[key], false
end

Monetization.ReviveOfferSeconds = 12
Monetization.MaxStoredReceipts = 100

return Monetization
