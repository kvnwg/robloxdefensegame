-- Elites: from wave From on, a few regular monsters (not minions, not bosses) come as elites: bigger, tougher, paying
-- more, with one power you can see in its own colour (monster variety, 2026-12-18; plan in
-- docs/design-review/monster-variety/PLAN.md). Chance grows from ChanceFrom at wave From to ChanceTo at wave 100; an
-- ELITE WAVE twist (Data.WaveTwists) makes it EliteChance. Server: Services.MonsterPowers. Model attribute Elite = the
-- kind's Id; clients draw a ring of light under it, a soft glow and a badge on its health bar (Controllers.MonsterFxController).
local Elites = {
	From = 21,
	ChanceFrom = 0.01, ChanceTo = 0.03, -- per regular spawn, wave From .. 100
	SizeMult = 1.3, HealthMult = 4, DamageMult = 1.5, CoinMult = 4,
}

Elites.List = {
	{ Id = "Swift", Name = "SWIFT", Color = Color3.fromRGB(255, 220, 60), Weight = 1, SpeedMult = 1.5 },
	{
		Id = "Armored", Name = "ARMORED", Color = Color3.fromRGB(90, 170, 255), Weight = 1,
		WardFrac = 0.6, -- its own shield (like a Ward, attribute Ward), share of its max health
		Refill = 8, -- refilled this long after it breaks
	},
	{
		Id = "Regenerating", Name = "REGENERATING", Color = Color3.fromRGB(90, 230, 120), Weight = 1,
		Frac = 0.03, -- heals this share of its max health a second
		After = 2, -- once it hasn't been hit for this long
	},
	{
		Id = "Explosive", Name = "EXPLOSIVE", Color = Color3.fromRGB(255, 130, 40), Weight = 1,
		Radius = 10, StructureMult = 5, PlayerMult = 1, -- blows up when it dies
	},
}

Elites.ById = {}
for _, e in ipairs(Elites.List) do
	Elites.ById[e.Id] = e
end

return Elites
