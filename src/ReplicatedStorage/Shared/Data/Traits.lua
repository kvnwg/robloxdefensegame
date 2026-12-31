-- Traits: random modifier on each rolled item. Better traits have lower Weight.
-- Id, Name, Description, Weight (pick weight), AppliesTo (item categories; "Barracks" = the trait group of
-- barracks, item.TraitGroup: their squad uses Damage, FireRate, Health, Range = engage radius, Regen = soldier
-- healing, CoinBonus),
-- Modifiers (stat -> multiplier). Stat keys: Damage, FireRate, Range,
-- Health, Regen, CoinBonus, Splash.
-- Structures don't heal (user request 2026-12-19, "remove regen on structures"): Util.ItemStats gives them no Regen,
-- Mending no longer rolls on them (an old structure that has it keeps the name), and StructureDescription is the
-- text shown on a structure (not a barracks: there Regen is its soldiers' healing, which stays). Traits.DescriptionFor.
-- Act: what it does and says instead on a new turret (an item with an Act; they have no Splash): its Modifiers replace the others,
-- and Blast makes everything it blows up reach that much wider (TurretActs t:Blast).
local Traits = {}

Traits.List = {
	{ Id = "Swift",     Name = "Swift",     Description = "+20% fire rate",           Weight = 100, AppliesTo = { "Turret", "Barracks" },                       Modifiers = { FireRate = 1.2 } },
	{ Id = "Sharp",     Name = "Sharp",     Description = "+25% damage",              Weight = 80,  AppliesTo = { "Turret", "Barracks" },             Modifiers = { Damage = 1.25 } },
	{ Id = "Sturdy",    Name = "Sturdy",    Description = "+30% health",              Weight = 100, AppliesTo = { "Turret", "Structure", "Barracks" },          Modifiers = { Health = 1.3 } },
	{ Id = "Lucky",     Name = "Lucky",     Description = "+10% Coins from its kills",Weight = 60, AppliesTo = { "Turret", "Barracks" },             Modifiers = { CoinBonus = 1.1 } },
	{ Id = "Keen",      Name = "Keen",      Description = "+15% range",               Weight = 90,  AppliesTo = { "Turret", "Barracks" },             Modifiers = { Range = 1.15 } },
	{ Id = "Ironclad",  Name = "Ironclad",  Description = "+40% health, +25% regen", StructureDescription = "+40% health", Weight = 90,  AppliesTo = { "Structure", "Barracks" },                    Modifiers = { Health = 1.4, Regen = 1.25 } },
	{ Id = "Mending",   Name = "Mending",   Description = "Regenerates health, +50% regen", StructureDescription = "No effect: structures don't heal", Weight = 70, AppliesTo = { "Turret", "Barracks" },    Modifiers = { Regen = 1.5 } },
	{ Id = "Explosive", Name = "Explosive", Description = "+30% splash radius",       Weight = 50,  AppliesTo = { "Turret" },                       Modifiers = { Splash = 1.3 },
		Act = { Description = "+10% damage, and its blasts reach 30% wider", Modifiers = { Damage = 1.1, Blast = 1.3 } } },
	{ Id = "Bulwark",   Name = "Bulwark",   Description = "+60% health, -10% damage", Weight = 40,  AppliesTo = { "Structure", "Turret", "Barracks" },          Modifiers = { Health = 1.6, Damage = 0.9 } },
	{ Id = "Prosperous",Name = "Prosperous",Description = "+25% Coins from its kills",Weight = 30,  AppliesTo = { "Turret", "Barracks" },             Modifiers = { CoinBonus = 1.25 } },
	{ Id = "Brutal",    Name = "Brutal",    Description = "+50% damage, -10% fire rate", Weight = 25, AppliesTo = { "Turret", "Barracks" },          Modifiers = { Damage = 1.5, FireRate = 0.9 } },
	{ Id = "Hawkeye",   Name = "Hawkeye",   Description = "+30% range, +10% damage",  Weight = 20,  AppliesTo = { "Turret", "Barracks" },                       Modifiers = { Range = 1.3, Damage = 1.1 } },
	{ Id = "Tempest",   Name = "Tempest",   Description = "+40% fire rate, +15% damage", Weight = 12, AppliesTo = { "Turret", "Barracks" },                    Modifiers = { FireRate = 1.4, Damage = 1.15 } },
	{ Id = "Immortal",  Name = "Immortal",  Description = "+100% health and regen", StructureDescription = "+100% health", Weight = 8,   AppliesTo = { "Structure", "Turret", "Barracks" },          Modifiers = { Health = 2, Regen = 2 } },
	{ Id = "Perfect",   Name = "Perfect",   Description = "+25% damage, rate, range and health", Weight = 3, AppliesTo = { "Turret", "Structure", "Barracks" }, Modifiers = { Damage = 1.25, FireRate = 1.25, Range = 1.25, Health = 1.25 } },
}

Traits.ById = {}
Traits.TotalWeight = 0
for _, t in ipairs(Traits.List) do
	Traits.ById[t.Id] = t
	Traits.TotalWeight += t.Weight
end

-- the text of a trait on an item: a structure (not a barracks) shows StructureDescription when there is one, a new turret Act's
function Traits.DescriptionFor(trait, item)
	if not trait then return nil end
	if item and item.Category == "Structure" and item.TraitGroup ~= "Barracks" and trait.StructureDescription then
		return trait.StructureDescription
	end
	if item and item.Act and trait.Act then return trait.Act.Description end
	return trait.Description
end

return Traits
