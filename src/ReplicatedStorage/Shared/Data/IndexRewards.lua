-- IndexRewards: permanent Luck bonuses for completing sections of the Item Index (solo only, D6).
-- A section is complete when every entry in it has been rolled at least once.
-- Kind: "Category" (all items of Category, world-exclusive items excluded), "WorldExclusives"
-- (all items exclusive to World), "Mutations", "Traits".
-- LuckBonus stacks multiplicatively: Index Luck = product of (1 + LuckBonus).
return {
	{ Id = "Turrets",     Name = "All common-pool turrets",    Kind = "Category", Category = "Turret",    LuckBonus = 0.10 },
	{ Id = "Structures",  Name = "All common-pool structures", Kind = "Category", Category = "Structure", LuckBonus = 0.10 },
	{ Id = "Weapons",     Name = "All common-pool weapons",    Kind = "Category", Category = "Weapon",    LuckBonus = 0.10 },
	{ Id = "Mutations",   Name = "Every mutation",             Kind = "Mutations",                        LuckBonus = 0.15 },
	{ Id = "Traits",      Name = "Every trait",                Kind = "Traits",                           LuckBonus = 0.10 },
	{ Id = "World1",      Name = "Grasslands exclusives",      Kind = "WorldExclusives", World = 1,       LuckBonus = 0.05 },
	{ Id = "World2",      Name = "Desert exclusives",          Kind = "WorldExclusives", World = 2,       LuckBonus = 0.05 },
	{ Id = "World3",      Name = "Snow exclusives",            Kind = "WorldExclusives", World = 3,       LuckBonus = 0.05 },
	{ Id = "World4",      Name = "Swamp exclusives",           Kind = "WorldExclusives", World = 4,       LuckBonus = 0.05 },
	{ Id = "World5",      Name = "Volcano exclusives",         Kind = "WorldExclusives", World = 5,       LuckBonus = 0.05 },
	{ Id = "World6",      Name = "Ocean exclusives",           Kind = "WorldExclusives", World = 6,       LuckBonus = 0.05 },
	{ Id = "World7",      Name = "Haunted forest exclusives",  Kind = "WorldExclusives", World = 7,       LuckBonus = 0.05 },
	{ Id = "World8",      Name = "Sky realm exclusives",       Kind = "WorldExclusives", World = 8,       LuckBonus = 0.05 },
}
