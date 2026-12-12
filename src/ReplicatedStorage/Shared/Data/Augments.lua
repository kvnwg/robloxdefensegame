-- Augments: offered 3 at a time after each boss wave; the pick lasts for the rest of the run.
-- Id, Name, Description, Weight (pick weight), Effect (string key handled by game logic),
-- Params (effect numbers), Stackable (may be picked more than once).
local Augments = {}

Augments.List = {
	{ Id = "MineChain", Name = "Chain Reaction", Description = "Mines chain-explode: each detonation triggers mines in its blast radius.", Weight = 100, Effect = "MinesChainExplode", Params = { ChainDamageMult = 0.5, ChainRadius = 12 }, Stackable = false },
	{ Id = "FreeRoll", Name = "Wave Gift", Description = "+1 free roll at the start of every wave.", Weight = 100, Effect = "FreeRollPerWave", Params = { Rolls = 1 }, Stackable = true },
	{ Id = "StructureHeal", Name = "Living Walls", Description = "Structures heal 2% max health per second.", Weight = 100, Effect = "StructureRegen", Params = { PctPerSecond = 0.02 }, Stackable = true },
	{ Id = "TurretSynergy", Name = "Battery Link", Description = "Turrets gain +5% range for each other turret within 25 studs (max +50%).", Weight = 90, Effect = "TurretRangePerNeighbor", Params = { MaxPct = 0.5, Radius = 25, RangePctPerTurret = 0.05 }, Stackable = false },
	{ Id = "LuckBoost", Name = "Fortune's Favor", Description = "+50% Luck for the rest of the run.", Weight = 80, Effect = "LuckMult", Params = { Mult = 1.5 }, Stackable = true },
	{ Id = "CoinSurge", Name = "Coin Surge", Description = "+25% Coins from all kills.", Weight = 100, Effect = "CoinMult", Params = { Mult = 1.25 }, Stackable = true },
	{ Id = "CoreShield", Name = "Core Barrier", Description = "The Core takes 20% less damage.", Weight = 90, Effect = "CoreDamageReduction", Params = { Reduction = 0.2 }, Stackable = true },
	{ Id = "Overclock", Name = "Overclock", Description = "All turrets fire 15% faster.", Weight = 100, Effect = "TurretFireRate", Params = { Mult = 1.15 }, Stackable = true },
	{ Id = "HeavyRounds", Name = "Heavy Rounds", Description = "All turrets deal +20% damage.", Weight = 100, Effect = "TurretDamage", Params = { Mult = 1.2 }, Stackable = true },
	{ Id = "BossBane", Name = "Boss Bane", Description = "+50% damage against bosses.", Weight = 70, Effect = "BossDamage", Params = { Mult = 1.5 }, Stackable = true },
	{ Id = "Discount", Name = "Clearance Sale", Description = "Rolls cost 15% less.", Weight = 80, Effect = "RollCostMult", Params = { Mult = 0.85 }, Stackable = true },
	{ Id = "BossLoot", Name = "Spoils of War", Description = "Bosses drop 5x Coins.", Weight = 60, Effect = "BossCoinMult", Params = { Mult = 5 }, Stackable = false },
	{ Id = "PlayerPower", Name = "Hero's Might", Description = "Your weapons deal +30% damage and you gain +30% max health.", Weight = 90, Effect = "PlayerBoost", Params = { HealthMult = 1.3, WeaponMult = 1.3 }, Stackable = true },
	{ Id = "Recycler", Name = "Recycler", Description = "Selling items gives 50% more Coins.", Weight = 70, Effect = "SellValueMult", Params = { Mult = 1.5 }, Stackable = true },
	{ Id = "MutationLuck", Name = "Mutagen", Description = "Mutation chances are doubled for the rest of the run.", Weight = 40, Effect = "MutationChanceMult", Params = { Mult = 2 }, Stackable = false },
	{ Id = "Resurgence", Name = "Second Wind", Description = "Once per run, the Core fully restores when it would be destroyed.", Weight = 30, Effect = "CoreRevive", Params = { Uses = 1 }, Stackable = false },
}

Augments.ById = {}
Augments.TotalWeight = 0
for _, a in ipairs(Augments.List) do
	Augments.ById[a.Id] = a
	Augments.TotalWeight += a.Weight
end

return Augments
