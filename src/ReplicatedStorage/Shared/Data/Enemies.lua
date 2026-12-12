-- Enemies: keyed by Id (and List). Stats are for wave 1; the world's Waves.HealthGrowthPerWave scales Health.
-- Id, Name, World, IsBoss, Health, Speed (studs/sec), Damage (per hit to Core/structures),
-- AttackRate (hits/sec), CoinReward, Size (scale), Color, FirstWave, Flying, Abilities (optional strings).
local Enemies = {}

Enemies.List = {
	{ Id = "ThistleWalker", Name = "Thistle Walker", World = "Grasslands", IsBoss = false, Health = 40,  Speed = 10, Damage = 5,  AttackRate = 1,   CoinReward = 5,  Size = 1,   Color = Color3.fromRGB(110, 170, 70),  FirstWave = 1,  Flying = false },
	{ Id = "DashHare",      Name = "Dash Hare",      World = "Grasslands", IsBoss = false, Health = 25,  Speed = 14, Damage = 4,  AttackRate = 1.5, CoinReward = 6,  Size = 0.8, Color = Color3.fromRGB(200, 170, 120), FirstWave = 5,  Flying = false },
	{ Id = "GnatSwarm",     Name = "Gnat Swarm",     World = "Grasslands", IsBoss = false, Health = 12,  Speed = 12, Damage = 2,  AttackRate = 2,   CoinReward = 2,  Size = 0.5, Color = Color3.fromRGB(80, 80, 60),    FirstWave = 8,  Flying = true,  Abilities = { "Swarm" } },
	{ Id = "SpitterToad",   Name = "Spitter Toad",   World = "Grasslands", IsBoss = false, Health = 60,  Speed = 8,  Damage = 8,  AttackRate = 0.8, CoinReward = 9,  Size = 1,   Color = Color3.fromRGB(70, 150, 120),  FirstWave = 12, Flying = false, Abilities = { "Ranged" } },
	{ Id = "ShieldBeetle",  Name = "Shield Beetle",  World = "Grasslands", IsBoss = false, Health = 90,  Speed = 9,  Damage = 7,  AttackRate = 1,   CoinReward = 12, Size = 1.1, Color = Color3.fromRGB(60, 90, 160),   FirstWave = 18, Flying = false, Abilities = { "Shielded" } },
	{ Id = "BoulderBrute",  Name = "Boulder Brute",  World = "Grasslands", IsBoss = false, Health = 180, Speed = 8,  Damage = 15, AttackRate = 0.7, CoinReward = 20, Size = 1.6, Color = Color3.fromRGB(130, 125, 120), FirstWave = 25, Flying = false, Abilities = { "Tank" } },

	{ Id = "HollowStump",      Name = "Hollow Stump",      World = "Grasslands", IsBoss = true, Health = 600,  Speed = 7, Damage = 40,  AttackRate = 0.5, CoinReward = 200,  Size = 3,   Color = Color3.fromRGB(120, 80, 45),  FirstWave = 10, Flying = false, Abilities = { "SummonMinions" } },
	{ Id = "ThornbackTitan",   Name = "Thornback Titan",   World = "Grasslands", IsBoss = true, Health = 1200, Speed = 7, Damage = 80,  AttackRate = 0.5, CoinReward = 800,  Size = 4,   Color = Color3.fromRGB(50, 120, 60),  FirstWave = 60, Flying = false, Abilities = { "Thorns", "SummonMinions" } },
	{ Id = "VerdantColossus",  Name = "Verdant Colossus",  World = "Grasslands", IsBoss = true, Health = 2500, Speed = 6, Damage = 200, AttackRate = 0.4, CoinReward = 5000, Size = 6,   Color = Color3.fromRGB(40, 200, 90),  FirstWave = 100, Flying = false, Abilities = { "Thorns", "SummonMinions", "Enrage" } },
}

Enemies.ById = {}
for _, e in ipairs(Enemies.List) do Enemies.ById[e.Id] = e end

return Enemies
