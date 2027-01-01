-- WaveTwists: some waves change what comes, not how much (monster variety, 2026-12-18; plan in
-- docs/design-review/monster-variety/PLAN.md). Waves Offset, Offset + Every, ... (5, 15, ..., 95) get the next twist
-- of the world's Twists list (Worlds.<w>.Twists, else Order), never a boss wave. A twist that has no monster of its
-- kind in the act's roster passes to the next one in the list. WaveMath.TwistFor(world, wave) picks it.
-- From: the first wave that gets one (15; the later ones keep theirs). Wave 5 was a STAMPEDE: a new player's Common
-- turrets didn't survive it (2027-01-01, docs/design-review/balance/MODEL.md section 8).
--
-- A twist wave keeps the same total monster health as a normal wave (HpMult): its count is the normal count x
-- HpMult x (average health of the normal mix / average health of the twist mix), within MinCountMult..MaxCountMult,
-- and what the clamp cuts off goes into each monster's health (WaveMath.TwistHealthMult).
-- Picks: which roster monsters come (Flying, Abilities, Speed); the roster's weights still decide among them.
-- Shown: RunState Twist = Id ("" otherwise), the WAVE banner's second line and a tag on the wave card (Name, Color).
local WaveTwists = {
	Offset = 5, Every = 10, From = 15,
	Order = { "Stampede", "Swarm", "Siege", "Brutes", "Elites" },
	HpMult = 1, MinCountMult = 0.3, MaxCountMult = 3,
}

WaveTwists.List = {
	{
		Id = "Stampede", Name = "STAMPEDE", Color = Color3.fromRGB(255, 176, 64),
		Picks = { Abilities = { "Charge", "Leap" }, MinSpeed = 13 }, -- chargers, leapers and runners
	},
	{
		Id = "Swarm", Name = "SWARM", Color = Color3.fromRGB(120, 220, 120),
		Picks = { Abilities = { "Swarm" } }, -- the pack monsters, flying or not
	},
	{
		Id = "Siege", Name = "SIEGE", Color = Color3.fromRGB(255, 96, 64),
		Picks = { Abilities = { "Explode", "Ranged" } },
		Extra = { Abilities = { "Tank" }, Share = 0.15 }, -- plus a few tanks
	},
	{
		Id = "Brutes", Name = "BRUTES", Color = Color3.fromRGB(176, 128, 255),
		Picks = { Abilities = { "Tank", "Shielded" } },
		SizeMult = 1.25, -- a bit bigger (health is still set by HpMult)
	},
	{
		Id = "Elites", Name = "ELITE WAVE", Color = Color3.fromRGB(255, 214, 72),
		Picks = nil, -- the normal mix
		EliteChance = 0.15, -- Data.Elites
	},
}

WaveTwists.ById = {}
for _, t in ipairs(WaveTwists.List) do
	WaveTwists.ById[t.Id] = t
end

return WaveTwists
