-- The Monster Flinger: a circus elephant that grabs a monster with its trunk, whirls it round over its head and bowls it through the
-- others. The bigger the monster, the wider the hole it leaves. Act: Services.Acts.MonsterFlinger.
return {
	Id = "MonsterFlinger", Name = "The Monster Flinger", Category = "Turret", Chance = 300e3, World = nil,
	Description = "Why bring your own cannonballs? The elephant uses the monsters. The bigger, the better they roll.",
	Color = Color3.fromRGB(224, 73, 60),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Monster bowling", Blurb = "Grabs a monster, whirls it round and bowls it through the others",
		Every = 2.7, Range = 58, Full = 8, Bank = 6, Lob = true,
		Tags = {
			{ Key = "Move", Label = "FLINGS ONE", Color = "Blue", Detail = "Throws a monster back into its own crowd. A boss is too heavy: it gets slapped with the trunk" },
			{ Key = "Blast", Label = "BOWLING", Color = "Orange", Detail = "Hits all it lands on and all it skids through. A bigger monster hits more of them, harder" },
		},
		-- its own numbers
		Grab = 0.22,          -- seconds the trunk takes to get there
		Whirl = 1,            -- seconds it goes round over the elephant's head
		Fly = 0.45,           -- seconds in the air
		Slide = 0.4,          -- seconds it skids on
		High = 10,            -- studs the throw may go up over what is in the way
		Skid = 12,            -- studs it skids
		Blast = 6.5,          -- studs round where it comes down; half of that to each side along the skid
		Normal = 1.5,         -- the radius of a monster that counts as 1x big; others from Small to Big times that
		Small = 0.85, Big = 1.6,
		Own = 0.9,            -- seconds of DPS for the one that is thrown
		Land = 0.55,          -- of the rest: this share where it comes down, the others along the skid
		Again = 8,            -- seconds until the same one is thrown again
		AtBoss = 2,           -- with a boss in reach every second throw goes at it
		Slaps = 3, SlapFor = 1.5, -- slaps for one that is too heavy, in so many seconds
	},
}
