-- Augments: offered 3 at a time after each boss wave; the pick lasts for the rest of the run.
-- Id, Name, Description, Weight (pick weight), Effect (string key handled by game logic),
-- Params (effect numbers), Stackable (may be picked more than once), Icon (Data.Icons key) and Group
-- (Augments.Groups: the colour band and label of its card in the picker).
local Augments = {}

-- Card colours per group, the same families as the Run Shop's groups (Data.RunUpgrades.Groups).
Augments.Groups = {
	Turrets = { Name = "TURRETS", Color = Color3.fromRGB(255, 120, 60) },
	Defense = { Name = "DEFENSE", Color = Color3.fromRGB(236, 64, 80) },
	Fortune = { Name = "FORTUNE", Color = Color3.fromRGB(70, 205, 90) },
	Coins = { Name = "COINS", Color = Color3.fromRGB(240, 170, 20) },
}

Augments.List = {
	{ Id = "FreeRoll", Icon = "Free", Group = "Fortune", Name = "Wave Gift", Description = "+1 free roll at the start of every wave.", Weight = 0, -- retired: rolls are free
	 Effect = "FreeRollPerWave", Params = { Rolls = 1 }, Stackable = true },
	{ Id = "StructureHeal", Icon = "Build", Group = "Defense", Name = "Living Walls", Description = "Structures heal 0.5% max health per second.", Weight = 100, Effect = "StructureRegen", Params = { PctPerSecond = 0.005 }, Stackable = true }, -- was 2%/s: far too strong (user 2026-12-16)
	{ Id = "TurretSynergy", Icon = "Auto", Group = "Turrets", Name = "Battery Link", Description = "Turrets gain +5% range for each other turret within 25 studs (max +50%).", Weight = 90, Effect = "TurretRangePerNeighbor", Params = { MaxPct = 0.5, Radius = 25, RangePctPerTurret = 0.05 }, Stackable = false },
	{ Id = "LuckBoost", Icon = "Luck", Group = "Fortune", Name = "Fortune's Favor", Description = "+50% Luck for the rest of the run.", Weight = 80, Effect = "LuckMult", Params = { Mult = 1.5 }, Stackable = true },
	{ Id = "CoinSurge", Icon = "Coin", Group = "Coins", Name = "Coin Surge", Description = "+25% Coins from all kills.", Weight = 100, Effect = "CoinMult", Params = { Mult = 1.25 }, Stackable = true },
	{ Id = "CoreShield", Icon = "Core", Group = "Defense", Name = "Iron Skin", Description = "You take 20% less damage from enemies.", Weight = 90, Effect = "CoreDamageReduction", Params = { Reduction = 0.2 }, Stackable = true },
	{ Id = "Overclock", Icon = "FireRate", Group = "Turrets", Name = "Overclock", Description = "All turrets fire 15% faster.", Weight = 100, Effect = "TurretFireRate", Params = { Mult = 1.15 }, Stackable = true },
	{ Id = "HeavyRounds", Icon = "Damage", Group = "Turrets", Name = "Heavy Rounds", Description = "All turrets deal +20% damage.", Weight = 100, Effect = "TurretDamage", Params = { Mult = 1.2 }, Stackable = true },
	{ Id = "BossBane", Icon = "Boss", Group = "Turrets", Name = "Boss Bane", Description = "+50% damage against bosses.", Weight = 70, Effect = "BossDamage", Params = { Mult = 1.5 }, Stackable = true },
	{ Id = "Discount", Icon = "Sell", Group = "Coins", Name = "Clearance Sale", Description = "Rolls cost 15% less.", Weight = 0, -- retired: rolls are free
	 Effect = "RollCostMult", Params = { Mult = 0.85 }, Stackable = true },
	{ Id = "BossLoot", Icon = "Trophy", Group = "Coins", Name = "Spoils of War", Description = "Bosses drop 5x Coins.", Weight = 60, Effect = "BossCoinMult", Params = { Mult = 5 }, Stackable = false },
	{ Id = "EagleEye", Icon = "Range", Group = "Turrets", Name = "Eagle Eye", Description = "All turrets gain +15% range.", Weight = 90, Effect = "TurretRange", Params = { Mult = 1.15 }, Stackable = true },
	{ Id = "Recycler", Icon = "Sell", Group = "Coins", Name = "Recycler", Description = "Selling items gives 50% more Coins.", Weight = 70, Effect = "SellValueMult", Params = { Mult = 1.5 }, Stackable = true },
	{ Id = "MutationLuck", Icon = "Mutation", Group = "Fortune", Name = "Mutagen", Description = "Mutation chances are doubled for the rest of the run.", Weight = 40, Effect = "MutationChanceMult", Params = { Mult = 2 }, Stackable = false },
	{ Id = "Resurgence", Icon = "Revive", Group = "Defense", Name = "Second Wind", Description = "Once per run, when every player is down, everyone gets back up.", Weight = 30, Effect = "CoreRevive", Params = { Uses = 1 }, Stackable = false },
}

Augments.ById = {}
Augments.TotalWeight = 0
for _, a in ipairs(Augments.List) do
	Augments.ById[a.Id] = a
	Augments.TotalWeight += a.Weight
end

return Augments
