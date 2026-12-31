-- The Junk Cannon: a brass-mouthed cannon with an overfull bag tied on its back. It fires what your own full bag deletes
-- (RollService:DiscardOverflow, t:Junk), and boots, pans and alarm clocks when there is nothing of yours. What it fires is only how it
-- looks and how it bounces: every shot does the same damage. Act: Services.Acts.JunkCannon.
return {
	Id = "JunkCannon", Name = "Junk Cannon", Category = "Turret", Chance = 15e3, World = nil,
	Description = "Bag full? Nothing goes to waste. What you didn't want, the monsters get. At speed.",
	Color = Color3.fromRGB(214, 160, 64),
	Mounts = { "Ground", "Roof", "Wall" },
	Act = {
		Label = "Your junk, at speed", Blurb = "Fires the items your full bag deletes, or boots and pans",
		Every = 0.95, Range = 58, Full = 8, Bank = 5, Lob = true,
		Tags = {
			{ Key = "Junk", Label = "FIRES JUNK", Color = "Orange", Detail = "What your full bag deletes comes out of this cannon. Nothing left: boots, pans and clocks. All of it hits as hard" },
			{ Key = "Blast", Label = "BOUNCES", Color = "Yellow", Detail = "Every piece bounces on in its own way and hits the monsters round every bounce" },
		},
		-- its own numbers
		Load = 0.2,           -- seconds a piece takes from the bag into the barrel
		Fly = 0.7,            -- seconds in the air
		High = 7,             -- studs the way goes up over a straight line
		Around = 7.5,         -- studs round where it first comes down: how many stand there makes the shot stronger, the same for every sort
		Bomb = 4,             -- from this rarity on (1 = Common, 4 = Epic) a deleted item is a bomb; a Common one is a pebble
		-- what it fires: Bounces = the times it comes down, Radius = studs hit round each, Step = studs from one to the next, Gap = seconds
		-- between them. A shot is worth the same whatever it is.
		Sorts = {
			Boot = { Bounces = 3, Radius = 5.5, Step = 5, Gap = 0.34 },    -- hops on, kicking
			Pan = { Bounces = 2, Radius = 7, Step = 4, Gap = 0.42 },       -- clang, clang
			Clock = { Bounces = 2, Radius = 7, Step = 5, Gap = 0.4 },      -- rings when it hits
			Pebble = { Bounces = 4, Radius = 5, Step = 4.5, Gap = 0.24 },  -- skips
			Block = { Bounces = 2, Radius = 7.5, Step = 3.5, Gap = 0.36 }, -- a piece of wall, heavy
			Cog = { Bounces = 3, Radius = 6, Step = 4.5, Gap = 0.32 },     -- what is left of a turret
			Bomb = { Bounces = 1, Radius = 10, Step = 0, Gap = 0.3 },
		},
		Trash = { "Boot", "Pan", "Boot", "Clock" }, -- in turn, when no item of yours is waiting
	},
}
