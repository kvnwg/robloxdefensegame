-- Monetization config (Phase 18).
-- !!! PLACEHOLDER IDS !!! Replace every Id = 0 with the real Game Pass / Developer Product id from the
-- Creator Dashboard after publishing. While an Id is 0 the item can't be bought; in Studio the shop
-- shows a "TEST" button that grants it for free so the effects can be tested.
-- PriceLabel is only shown in the UI (the real price is set on the dashboard).
local Monetization = {}

Monetization.GamePasses = {
	DoubleCash = { Id = 0, Name = "2x Cash", Description = "Earn double Cash from every run (solo).", PriceLabel = "R$ 399", Order = 1 },
	AutoRoll   = { Id = 0, Name = "Auto Roll", Description = "Turn Auto Roll on any time: rolls automatically whenever you have the Coins.", PriceLabel = "R$ 299", Order = 2 },
	QuickRoll  = { Id = 0, Name = "Quick Roll", Description = "Roll reveals play twice as fast (stacks with Roll Speed).", PriceLabel = "R$ 149", Order = 3, RevealMult = 0.5 },
	ExtraSlots = { Id = 0, Name = "+20 Slots", Description = "+20 inventory slots in every run.", PriceLabel = "R$ 199", Order = 4, Slots = 20 },
}

-- Grant: what the server gives. Kind = Potion | TraitRerolls | Revive | AutoRoll (Seconds).
Monetization.Products = {
	LuckPotion    = { Id = 0, Name = "Luck Potion", Description = "2x Luck for 15 minutes.", PriceLabel = "R$ 49", Order = 1, Grant = { Kind = "Potion", PotionId = "Luck2x", Amount = 1 } },
	LuckPotion3   = { Id = 0, Name = "3 Luck Potions", Description = "Three 2x Luck potions.", PriceLabel = "R$ 129", Order = 2, Grant = { Kind = "Potion", PotionId = "Luck2x", Amount = 3 } },
	TraitRerolls5 = { Id = 0, Name = "5 Trait Rerolls", Description = "Reroll item traits.", PriceLabel = "R$ 49", Order = 3, Grant = { Kind = "TraitRerolls", Amount = 5 } },
	TraitRerolls20 = { Id = 0, Name = "20 Trait Rerolls", Description = "A big stack of Trait Rerolls.", PriceLabel = "R$ 149", Order = 4, Grant = { Kind = "TraitRerolls", Amount = 20 } },
	AutoRoll10    = { Id = 0, Name = "10 min Auto Roll", Description = "10 minutes of automatic rolling (used in your current or next run).", PriceLabel = "R$ 79", Order = 5, Grant = { Kind = "AutoRoll", Seconds = 600 } },
	Revive        = { Id = 0, Name = "Revive", Description = "Gets everyone back up once when the whole team is down (one revive per run).", PriceLabel = "R$ 99", Order = 6, Grant = { Kind = "Revive" } },
}

Monetization.ReviveOfferSeconds = 12
Monetization.MaxStoredReceipts = 100

return Monetization
